# Scribbler — plan

A wall-hanging two-belt pen plotter (polargraph), built on the mechanics and kinematic model of
[nikivanov/mural](https://github.com/nikivanov/mural) and on the house firmware scaffolding of
DoorOpener / QlockThreeW32: own setup portal, Svelte 5 UI in the house look, expert lock, debug
tab with log ring, storage explorer, OTA over a GitHub release channel, first-flash page.

Status: **planning** — nothing is built yet. Written 2026-11-12.

---

## 0. The board is undecided

Two candidates, and the firmware is written so that either works (all pins in `Board.h`):

- **(A) Mural's board** — the "TMC2209 Pen/Laser FluidNC CNC Controller" (Bart Dring's design,
  sold through Elecrow / V1 Engineering; the Tindie listing is marked retired). Mural's firmware
  builds for `board = esp32dev`: a **classic ESP32 (WROOM)**, not an ESP32-S3. Mural ships no PCB
  of its own.
- **(B) An own board around the XIAO ESP32-S3 Plus** with the two TMC2209 on the board itself, no
  StepSticks — the house standard without deviations. The open risk is the TMC2209 circuit; §0.2
  is about exactly that.

Recommended order: firmware against a **breadboard rig** first (XIAO S3 Plus + two UART-capable
TMC2209 StepSticks, e.g. BTT V1.3 with the PDN_UART jumper set). It talks to the drivers exactly
like the integrated chips will — same UART, same addresses, same registers — so firmware and PCB
risk are separated: when the own board arrives and misbehaves, the firmware is already known good.

### 0.1 If it becomes board (A): the classic-ESP32 deviations

Before anything else, **look at the module**: `esptool chip-id` and `esptool flash-id` settle chip,
flash size and PSRAM in a minute. If it is a classic ESP32, the house standard applies with these
deviations (each one written down in `platformio.ini` / `partitions.csv` with its reason, the way
the XIAO ones are):

| House standard (XIAO S3 Plus) | Classic ESP32 on the Pen/Laser board |
|---|---|
| 16 MB flash, 2 × 3 MB OTA, ~9.9 MB LittleFS | almost certainly **4 MB**: 2 × 1.75 MB OTA, ~384 kB LittleFS (enough for the ~170 kB UI; jobs live on the SD card, not in LittleFS) |
| native USB, `before_reset = usb-reset` | USB-UART bridge → the default reset works; drop `usb-reset` |
| octal PSRAM, `-DBOARD_HAS_PSRAM` | WROOM has **no PSRAM** → drop the flag; the heap is ~300 kB, which rules out buffering whole jobs in RAM (Mural streams from SD for this reason) |
| bootloader at `0x0` | bootloader at **`0x1000`** — `web_tools_manifest.py` must not hard-code the S3 offset, or the first-flash page writes a board that boots to nothing |
| pioarduino fork, Arduino core 3.3.x | unchanged — the fork supports the classic ESP32 too |
| TX power 13 dBm from the event handler | unchanged — keep it; the board runs off a USB-C PD brick through a trigger module and a 3.3 V regulator nobody has measured yet |

### 0.2 If it becomes board (B): TMC2209 on the board, without StepSticks

What a StepStick hides and an own board has to provide — per driver, after the TMC2209 datasheet
(rev 1.08, "Typical application") and the TMC2209-BOB / SilentStepStick schematics, which are the
references to copy from:

| Item | Value / note |
|---|---|
| Part | **TMC2209-LA** (QFN28, exposed pad) — or **TMC2226-SA** (HTSSOP28): same register set and UART, better thermal path, inspectable joints. Check JLCPCB stock for both before choosing. |
| VS (motor supply) | 4.75–29 V; ≥ 100 µF low-ESR bulk near each driver **plus** 100 nF at each VS pin. The bulk cap is what protects the driver when the PD supply is hot-plugged — the classic way to kill a TMC. |
| Charge pump | 22 nF CPO–CPI, 100 nF VCP–VS |
| 5VOUT (internal LDO) | 4.7 µF + 100 nF to GND. It does **not** feed VCC_IO: VCC_IO comes from the XIAO's 3.3 V so the logic levels match |
| Sense resistors | 2 × 0.11 Ω (≥ 0.5 W, 1206/2010) on BRA/BRB → ~1.7 A RMS max with `vsense=0`; the 1 A pancake motors run at ~0.7 A. Internal-Rsense mode exists but is less accurate — keep the resistors. |
| UART | PDN_UART pin, single-wire. MCU TX → 1 kΩ → bus, MCU RX directly on the bus (as on the FYSETC/BTT boards). Both drivers on one bus, **address by MS1/MS2 straps**: left = 0 (GND/GND), right = 1 (VCC_IO/GND). With MS1/MS2 used as address, microsteps come from the UART — which is what we want anyway. |
| Microstep / mode straps | SPREAD → GND (StealthChop default), INDEX unconnected or to a test pad, CLK → GND (internal clock) |
| ENN | one shared MCU pin, pulled **up** (10 kΩ) so the motors stay off while the ESP32 boots and its pins float |
| DIAG | to MCU (StallGuard homing) — or to test pads only, StallGuard can also be polled over UART (`SG_RESULT`) |
| Thermal | exposed pad → ≥ 9 vias into a GND plane on the bottom; 2 layers suffice at 0.7 A, 4 layers if the current is to go above 1 A (*decided:* 4 layers, §0.6) |
| Motor connectors | JST-XH 4-pin, coil order as on the stepper datasheet — check the coil pairing of the actual motors with a multimeter before the first power-up |

Power path of the whole board: USB-C PD sink (**CH224K**, voltage set by resistor: 20 V or 15 V)
→ VS; buck converter → 5 V for servo (MG90S stall current ~1 A — the buck must take it) and the
XIAO's 5 V pin. **Diode or ideal-diode between that 5 V and the XIAO's 5 V pin**: the XIAO ties
its 5 V pin to USB VBUS, so without it the board back-feeds into the PC's USB port whenever both
are plugged in.

**Load switch between VBUS and VS** (85 x 60 board 2026-11-19; the 80 x 80 board follows): the
bulk capacitance on VS (~450 µF) is far above the 10 µF USB-C allows on VBUS before a contract,
and the source sees it as a short at plug-in. P-MOSFET Q1 (AO4407A, -30 V, SOIC-8), source on
VBUS, drain on VS, so its body diode blocks VBUS -> VS. The CH224A's PG (open drain, low once the
negotiated voltage is good) pulls the gate down through R27 100k against R26 100k to VBUS:
V_GS = -10 V at 20 V, inside the ±20 V limit. C33 150 nF from gate to drain (Miller) slows the
turn-on to ~1 V/ms, ~20 ms from 0 to 20 V, ~0.45 A of inrush into the bulk caps. C33 must not go
to GND: at hot-plug it would hold the gate at 0 V and switch Q1 on before PG says anything.

**Pin budget on the XIAO ESP32-S3 Plus.** Needed:

| Function | Pins |
|---|---|
| STEP L/R, DIR L/R | 4 |
| ENN (shared) | 1 |
| TMC UART (single-wire: TX via 1 kΩ + RX) | 2 (1 with half-duplex tricks — not worth it) |
| DIAG L/R | 2 (optional) |
| Pen servo | 1 |
| OLED (I2C SDA/SCL) | 2 |
| microSD (SPI: SCK, MISO, MOSI, CS) | 4 (3 in SD_MMC 1-bit mode) |
| **Total** | **14–16** |

The standard XIAO has 11 GPIO — not enough. The **Plus** adds 9 castellated pads on the back
(~20 GPIO). The D11–D19 → GPIO mapping differs between Seeed's wiki pages (D11 = GPIO38 in one,
GPIO42 in another); **take it from the Plus schematic, not the wiki**, before routing. Avoid the
strapping pins (GPIO0, 3, 45, 46) for STEP/DIR/ENN — a pulse at boot moves a motor.

### 0.3 Sensors: an IMU yes, shaft encoders no (footprint only)

Discussed 2026-11-12. The error budget of a polargraph, in orders of magnitude (31.9 mm pulley
circumference):

| Error source | Size | Seen by a shaft encoder? |
|---|---|---|
| step resolution at 1/16 | 0.01 mm | yes — already negligible |
| microstep angle error (±5 % of a full step) | ±0.01 mm, not cumulative | yes — irrelevant |
| lost steps | zero or catastrophic | **yes** |
| effective pulley diameter off by 0.5 % | ~5 mm over 1 m of belt | no |
| anchor distance d mismeasured by ±2 mm | several mm distortion at the edges | no |
| belt length at homing (stop screw) | ±0.5 mm | no |
| tilt γ, belt elongation | mm range, modelled | no |
| pen friction on the wall, sway | ~0.5–1 mm hysteresis | no |

A shaft encoder measures what the stepper already knows; everything between the shaft and the pen
tip — pulley, belt, geometry, tilt, friction — is invisible to it, and that is where the
millimetres are. (Rotator was the opposite case: gearing and backlash sat *behind* the motor, and
the output angle was the quantity that mattered.) What encoders could still do — detect lost steps,
and tell after a power cut whether the bot pulled the belts while the drivers were off — is covered
by StallGuard and, for the power cut, only within half a turn of ~30 turns per metre, so it does not
replace homing either. They would also need double-shaft motors, since the pulley sits on the only
shaft of a typical pancake stepper.

Decisions:

- **IMU on the board: Bosch BMI270** (accelerometer + gyro, on the OLED's I2C bus — no extra pin;
  in stock). The electronics ride on the bot, so it measures γ directly — the quantity the kinematic
  model only estimates. Uses: validate the model; self-calibration (measured vs. predicted γ over the
  area points at a wrong d or pulley diameter); detect sway and limit acceleration accordingly;
  detect "taken off the wall" and a slipped belt.
  - Why not the ADXL345 (the Klipper classic): it is accelerometer-only, and while the bot moves an
    accelerometer sees path acceleration on top of gravity, so it yields γ only at standstill. The
    BMI270's gyro measures the rate of γ itself (rotation about the wall normal); a complementary /
    Mahony filter gives γ during motion and separates sway from tilt. The ADXL345's strength, a
    3.2 kHz data rate for resonance measurement, is not needed — the bot sways at a few Hz.
  - Resolution needed: 0.1° of γ at a ~40 mm lever to the pen tip is ~0.07 mm — comfortably within
    the BMI270 (16 bit, ~0.06 mg/LSB at ±2 g) with averaging.
  - The BMI270 needs Bosch's ~8 kB config blob uploaded on every power-up (Bosch API / SparkFun
    library do this) — flash cost and a few ms at boot.
  - Mounting offset: the board is never exactly parallel to the bot's axis. Calibrate it once, at a
    point where the model predicts γ ≈ 0 or from two positions 180° apart, and store it in NVS.
- **No shaft encoders in the concept.** Footprints for two (MT6701 or AS5047P) under the motor
  shafts as an **unpopulated option**, so the experiment stays possible without the design depending
  on it. *Superseded 2026-11-15:* the finished schematic drops the option and
  grounds the drivers' encoder inputs.
- **Driver choice stays open** — see §0.4.

### 0.4 Driver: TMC2209 (UART) or TMC2240 (SPI or UART)

The TMC2209 has **no SPI**; going to SPI means changing the driver. The candidate is the
**TMC2240**: SPI or UART, up to 36 V / 2.1 A, StallGuard 2 and 4, and **integrated current
sensing — no sense resistors**, which removes the part of the §0.2 circuit with the most to get
wrong. Not yet checked: JLCPCB stock and price.

Pin budget with SPI (two drivers, plus the optional encoders):

| Function | Pins |
|---|---|
| SCK, MOSI, MISO | 3 |
| CS × 2 drivers (+ 2 encoders) | 2 (4) |
| STEP/DIR × 2, ENN | 5 |
| DIAG × 2 (optional) | 2 |
| Servo | 1 |
| I2C (OLED, IMU) | 2 |
| microSD — **SD_MMC 1-bit, never on the shared SPI bus** | 3 |
| **Total** | **16–20** |

Twenty is everything the XIAO Plus has. The SD card stays off the shared bus regardless: it needs a
slow clock during init, some cards do not release MISO cleanly, and long writes hold the bus while
the motion task needs the drivers.

The firmware hides the choice behind a thin driver layer (`Driver::begin`, `setCurrent`,
`setMicrosteps`, `status`, `stallValue`), so the breadboard rig with TMC2209 StepSticks stays
valid whichever driver the board gets.

### 0.5 OLED

Part of the build: 0.91" SSD1306, 128 × 32, I2C (as in Mural). It shows what the web UI cannot when
there is no network: in portal mode the AP name and `192.168.4.1`; otherwise hostname/IP, state,
progress and the current error code. Optional at runtime — a missing display is detected and
skipped, never a boot failure.

### 0.6 PCB: stackup and net classes

Decided 2026-11-18: **four layers**, JLCPCB's standard stackup **JLC04161H-7628**, 1.6 mm, no
impedance control ordered. Signals outside, planes inside:

| Layer | Use | Material | Thickness | εr |
|---|---|---|---|---|
| F.Cu | signals | copper 1 oz | 0.035 mm | |
| prepreg | | 7628 | 0.2104 mm | 4.4 |
| In1.Cu | **GND**, solid | copper 0.5 oz | 0.0152 mm | |
| core | | FR4 | 1.065 mm | 4.6 |
| In2.Cu | power: VS (20 V) everywhere, islands +5V, +5VD, +3.3V (85 x 60: also VBUS) | copper 0.5 oz | 0.0152 mm | |
| prepreg | | 7628 | 0.2104 mm | 4.4 |
| B.Cu | signals | copper 1 oz | 0.035 mm | |

B.Cu references In2, which is split into islands: a B.Cu trace crossing an island boundary loses
its return path. USB runs on F.Cu over the solid GND throughout; B.Cu takes short and slow nets,
or runs along island boundaries.

Two boards share stackup, net classes and circuit (2026-11-19): `hardware/pcb` is 80 x 80 mm,
`hardware/pcb-85x60` is 85 x 60 mm with the same top row (XIAO, both TMCs, motor headers) and
the rest rearranged - M2 corner holes with room for a standoff, 10 x 10 mm kept free around each
TMC for a heatsink, SD beside USB-C at the bottom edge, buck bottom right. The islands below are
the 80 x 80 board's; the 85 x 60 one has the same four nets on In2, shaped to its layout (VS one
piece, +5V from D1 past U8 to the buck, 3V3 with a tongue under the SD pull-ups), plus a
**VBUS** island for the load switch: the lower left from just under the I2C lanes (y 89.3) down
and east under the SD card to J1 - it carries J1's VBUS vias, the CH224A block, the TVS D2 and
Q1's sources; Q1's drains go up into VS through four vias above the island's edge.

The islands as routed on the 80 x 80 board (2026-11-18), each fed through vias, priority above
the VS fill:

- **+5V**: the buck output - a strip right of centre (x 109.5-116 from y 86.5 down) to D1's anode
  vias, widening under the buck and L1. The servo headers sit over VS, so their +5V is a 1 mm
  F.Cu trace from D1's +5V vias.
- **+5VD** (after D1): the strip's upper end (x 109.5-116, y 61.5-86.1), from D1's cathode via up
  to the XIAO's 5V pad. It replaced a B.Cu +5VD trace that walled off the XIAO from U5: with it
  gone, the left-column signals for U5 run on B.Cu under the module.
- **+3.3V**: around the LDO, IMU and pull-ups (x 92.5-109, y 84-105); farther 3.3 V loads (TMC
  SLEEPN/VCC_IO, display, index header, SD card) hang on B.Cu traces from it.

SPI and the TMC control lines needed B.Cu to cross each other and the I2C pair (U6's SPI pins
face the board edge, and the XIAO's pad order differs from both TMCs'); SD CLK/D0 run on F.Cu
between the USB pair and the 3.3 V feed, CMD on B.Cu. All of them are slow next to their
rise times over these lengths (SPI a few MHz, SD at most 40 MHz over ~50 mm), and In1 GND sits
under every B.Cu run as well, one core further away.

Net classes (mm; vias within JLCPCB's standard, drill ≥ 0.3, ring ≥ 0.15):

| Class | Track | Clearance | Via Ø / drill | Nets |
|---|---|---|---|---|
| Default | 0.20 | 0.20 | 0.6 / 0.3 | signals |
| USB | 0.30, pair gap 0.20 | 0.20 | 0.6 / 0.3 | `USB_D+`, `USB_D-` |
| Motor | 0.80 | 0.25 | 0.8 / 0.4 | coil nets `/MOT_L_*`, `/MOT_R_*` |
| Power_VS | 1.00 | 0.25 | 0.8 / 0.4 | `VS`, `VBUS` (USB-C side of the load switch Q1), buck switch node - not 0.30: the TMC2240's VS pins sit 0.25 mm from its coil outputs |
| Power_5V | 1.00 | 0.20 | 0.8 / 0.4 | `+5V`, `+5VD` (servos) |
| Power_3V3 | 0.50 | 0.20 | 0.6 / 0.3 | `+3.3V` |
| GND | 0.50 | 0.20 | 0.6 / 0.3 | `GND` |

Why these numbers: the USB pair is ~90 Ω differential on the 0.21 mm prepreg (Hammerstad and
IPC-2141, with solder mask) - check it in JLCPCB's impedance calculator. 0.30 / 0.20 rather than
0.25 / 0.15 (also ~90 Ω): a pair gap below the class clearance is a DRC error along the whole
pair. The S3 runs USB full speed only, so length match and short routing matter more than the
exact impedance; the pair is matched XIAO pad to J1's B pad, the A-pad branches are stubs. 1 A RMS coil
current (peaks ~1.4 A) would take 0.5 mm on 1 oz; 0.8 mm leaves margin, and a layer change takes
two vias. VS carries both motors, +5V up to four servos.

Konnect (≥ 0.13; `create_netclass`, `assign_net_to_class`, written to the `.kicad_pro` while
KiCad is closed) holds the class values and the patterns: `USB_D*` and `*ESP_USB_D*` (both sides
of the 22 Ω resistors), `/MOT*` (schematic labels carry the sheet path), the power nets by name.
Konnect cannot set the diff-pair width/gap nor the physical stackup (it reads the stackup with
`get_board_stackup`); both are entered in Board Setup. `scripts/pcb_setup.py` sets the layer
count through KiCad's IPC API - that API's `SetNetClasses` drops class values (KiCad 10.0.5), so
the script only reports what is missing.

---

## 1. What we take from where

### From Mural (re-implemented, not copied file by file)

- **Mechanics and BOM**: two NEMA17 pancake steppers, GT2 16T pulleys + 6 mm belt, MG90S pen-lift
  servo, USB-C PD supply + trigger, microSD, optional 0.91" SSD1306 OLED. STLs from the repo.
- **Kinematic model** (`KinematicModel.md`, `Movement::getBeltLengths`): not just two hypotenuses
  but the bot as a rigid body that tilts by γ — tangent points of both belts at the pulleys, belt
  angles, belt forces from the bot's weight, torque equilibrium solved for γ (iterated, warm-started
  from the last position), out-of-plane leg to the wall (`midPulleyToWall` = 41 mm), and belt
  elongation `L / (1 + 5e-5·F)`. Constants: pulley axis distance 89.5 mm, pulley Ø 10.149 mm
  (calibratable), centre of mass 10 mm below the axes, 0.55 kg.
- **Drawing-area convention**: origin at the left anchor, +y down; drawing area starts 0.25·d below
  and 0.2·d inside the anchors, so it is 0.6·d wide. One SVG unit = 1 mm.
- **Calibration flow**: set anchor distance → retract belts onto the stop → extend to home
  (centre, 350 mm down) → pen-down angle → pulley-diameter ("e-steps") calibration → draw.
- **Job format on SD** (`d<total>`, `h<height>`, `x y` lines, `p0`/`p1`): kept **compatible**, so
  Mural's browser pipeline output can be plotted from day one and our own pipeline can be checked
  against it.
- **The idea of the browser doing the heavy lifting**: SVG → flattened polylines → clipped →
  deduplicated → path-ordered → optional hatch infill → command file, all in a web worker.

### From the house scaffolding (copied from DoorOpener, see the `xiao-esp32s3-project` skill)

`main.cpp` mode split (portal **or** app, never both), `Portal`, `WebRoutes`, `OtaUpdate`, `Expert`,
`LogBuffer`, `FileRoutes`, `NvsRoutes`, `Settings`; Svelte 5 SPA + portal from one Vite build,
shared `app.css` and `lib/`; de/en locales; error codes instead of prose; `server.js` mock with the
same contract; release workflow (edge/stable), first-flash page on GitHub Pages.

### From Rotator

`FastAccelStepper` + TMC2209 over UART (Rotator uses the janelia `TMC2209` library at 250 kBd) —
already proven on your hardware. This replaces Mural's AccelStepper + TMCStepper.

### What we deliberately do differently from Mural

| Mural | Scribbler | Why |
|---|---|---|
| AccelStepper polled from `loop()`, acceleration = 999 999 999 | FastAccelStepper (hardware step generation) fed from a motion task on core 1 | step timing must not depend on how long an HTTP handler takes; infinite acceleration loses steps / shakes the bot at higher speeds |
| constant speed, segments chopped into fixed mm increments | time-sliced interpolation along the path with a trapezoidal profile and junction-deviation lookahead | faster plots at the same quality, no stop-and-go at every vertex |
| ESPAsyncWebServer + WiFiManager | the house `WebServer` + own portal | one stack across all projects; the portal looks like the app |
| state machine as "phases" each refusing most calls | one explicit state enum, one `canDo(action)` table, codes for every refusal | the UI can grey out what the device would refuse anyway |
| `ESP.restart()` at the end of every job | stays up; pen up, travel home, `Idle` | a restart is not a state transition |
| no pause / resume | pause, resume, stop; checkpoint (job, byte offset, last x/y) in NVS every n mm | resume after a power cut or a dried-out pen |
| 1/8 µstep, fixed 707 mA | 1/16 µstep, StealthChop, current and microsteps as settings | quieter, and the bot's mass differs from build to build |
| homing against a stop screw by eye | same stop, optionally detected by StallGuard (DIAG on GPIO 36/39) | later phase, see §5 |

---

## 2. Architecture

```
            ┌────────────────── core 0 ──────────────────┐   ┌────────── core 1 ──────────┐
 browser ──►│ WebServer: /plot/* /jobs/* /calib/* /jog/* │   │ Motion task                 │
 (SPA,      │            + house routes (wifi, ota, fs,  │   │  segment queue ◄─ JobRunner │
 worker)    │              nvs, expert, log)             │   │  planner (trapezoid, LA)    │
            │ JobRunner: streams SD file → segments ─────┼──►│  slicer (Δt = 5–10 ms)      │
            │ Pen (servo, LEDC)                          │   │  Kinematics::beltSteps(x,y) │
            │ Display (OLED, optional)                   │   │  → FastAccelStepper queues  │
            └────────────────────────────────────────────┘   └─────────────────────────────┘
```

Firmware modules (new ones; the house modules keep their names):

| Module | Owns | Is not |
|---|---|---|
| `Board.h` | the pin map and board facts, one block per board | configurable at runtime |
| `Kinematics.*` | pure maths: (x, y) in image mm → (left, right) belt length in mm, and the inverse; the tilt solver | aware of steppers, time or Arduino — builds on the host |
| `Planner.*` | segment queue, trapezoidal profile, junction lookahead, time slicing | aware of belts — it plans in Cartesian mm |
| `Motion.*` | the motion task, FastAccelStepper, TMC2209 setup, enable, position bookkeeping, homing | the place the job file is parsed |
| `Pen.*` | servo angle, up/down with ramp, the pen-down angle | blocking — the planner waits for it via a pen segment |
| `Display.*` | the SSD1306: one screen per state, refreshed on change, not per frame | required — absent display = no-op |
| `Imu.*` | the accelerometer: tilt γ, sway, "off the wall" | an input to the kinematics — it validates and calibrates, it does not steer |
| `Driver.*` | the TMC behind a thin interface: current, microsteps, status, stall value | step generation — that is FastAccelStepper in `Motion` |
| `JobRunner.*` | reading the job from SD, progress by distance, pause/resume/stop, checkpoints | a file manager — `/jobs/*` and the explorer do that |
| `PlotterState.*` | the state enum, the transition table, `canDo()`, the refusal codes | where anything moves |
| `SdStore.*` | mounting the card, the third store in the storage explorer | required for boot — the device runs without a card, it just cannot plot |
| `PlotRoutes.*` | `/plot/*`, `/jobs/*`, `/calib/*`, `/jog/*` | the house routes, which stay in `WebRoutes` |

`Kinematics` is the one module that gets **host unit tests** (`pio test -e native`): a table of
(x, y) → belt lengths computed with Mural's algorithm is the reference; ours must match it to
< 0.01 mm before it is allowed near a motor.

### Settings (NVS namespace `scribbler`)

Anchor distance, pulley diameter, pen-up / pen-down angle, draw speed, travel speed, acceleration,
motor current, microsteps, home position, bot mass and geometry (expert), hostname, OTA fields.
Three places per field, as in the house `Settings` module.

### REST contract (project part; house routes unchanged)

```
GET  /currentState            state, position, progress, settings — the landing tab polls this
POST /plot/start   {job}      POST /plot/pause   POST /plot/resume   POST /plot/stop
GET  /jobs                    list on SD: name, size, total distance, height
POST /jobs/upload?name=       streamed, chunked like Mural's (offset/total/final), into /jobs/
GET  /jobs/read?name=         POST /jobs/delete {name}
POST /calib/anchor  {mm}      POST /calib/retract   POST /calib/home
POST /calib/pen     {angle}   POST /calib/pulley    {measured mm}
POST /jog           {left|right|x|y, mm}            POST /motors {enabled}
```

Refusals are codes: `notHomed`, `busy`, `noCard`, `cardFull`, `outsideArea`, `uploadOutOfOrder`,
`noJob`, … each with an `err_*` key in `de.js` and `en.js`.

### Web UI tabs

- **Plot** (landing, open while locked): state, live position on a sketch of the wall, progress,
  start / pause / stop, pen up/down.
- **Jobs**: SVG/image import → web worker pipeline → preview with travel moves and estimated time →
  upload; list of jobs on the card.
- **Setup**: the calibration wizard, one step per screen, each step only enabled in the state
  that allows it.
- **Jog**: belts individually and in x/y, motors off.
- **WLAN** — open. **Update, Debug, Storage** (LittleFS + NVS + SD) — behind the expert lock.

The worker pipeline is written fresh in TypeScript/JS, using Mural's structure as the map
(flatten → trim → dedupe → optimise → infill → toCommands). If any of Mural's worker code is taken
over, it carries attribution and stays non-commercial (see §4).

---

## 3. Phases

Each phase ends with something checkable on the device, not with a green build.

1. **Scaffold** — run the `xiao-esp32s3-project` skill on a bare XIAO ESP32-S3 Plus: build,
   portal, WLAN, OTA, expert, debug, storage working. `Board.h` with the breadboard-rig pin map
   (and Mural's map for board A, checked against `tmc2209_Pen_Laser.h` in bdring/TMC2209_Pen_Laser,
   if that board turns up). OLED shows AP/IP from day one.
2. **Kinematics on the host** — `Kinematics` + native tests against a reference table generated
   from Mural's algorithm. A small page in the mock (or a script) that draws the belt lengths and
   the tilt γ over the drawing area.
   *Done 2026-11-15 (Mural-faithful port, 359-point reference, CI runs it).* Two findings in
   Mural's solver that matter for our time-sliced planner, both visible in the reference table:
   - **No convergence after a jump.** The torque search moves at most 2° per iteration and gives
     up after 20, so a pose > ~40° of tilt away from the warm start comes out wrong (a jump across
     the area lands at −3.8° instead of +22.4°). Mural hides this by chopping every move into 1 mm
     pieces. Handled by `Model::settle()` for the first pose after homing, resume or a jog.
   - **Limit cycle at standstill.** The 0.2° search grid is anchored at the warm start, so solving
     the same point repeatedly alternates between two grid values (22.4° ↔ 22.6° at a top corner)
     — ~0.07 mm of belt, i.e. several microsteps of chatter when the planner's 5–10 ms slices
     barely move.
   *Both fixed 2026-11-15* by a continuous solver (`Model::solve()`: bracket the root of the full
   torque balance, refine with Illinois) — within 0.11° / 0.072 mm of Mural wherever Mural
   converges, identical for any route to a point, smooth along a line (second difference
   4e-4 mm vs. Mural's 0.13 mm). Mural's solver stays as `solveMural()` for the reference test.
3. **Motors** — TMC2209 over UART (`test_connection`, current, microsteps, StealthChop), FastAccelStepper,
   jog endpoints, the Jog tab. Debug tab shows driver status (`DRV_STATUS`, temperature flags).
   *Built 2026-11-15, not yet on hardware:* the board has TMC2240 over SPI instead (`Driver`),
   FastAccelStepper 2.0.1 (`Motion`), belt jog and stop, driver status — all in a Hardware tab
   behind the expert lock rather than a separate Jog tab; the user-facing jog comes with the
   state machine in phase 4. Also built: `Pen` (non-blocking ramp), `Display`, `Imu` (BMI270,
   complementary filter).
4. **Calibration flow** — state machine, Setup wizard, settings persisted. Draw a 100 mm square
   in four positions of the wall; pulley-diameter calibration from the measured result.
   *Built 2026-11-15, not yet on hardware:* `Plotter` (states, refusal codes, retract → home →
   hang, XY jog and go-home in belt space), `PlotRoutes` (open), the Setup tab, anchor distance
   and pulley as settings. The pulley is calibrated by paying out a measured length rather
   than from a drawn square - Mural's way, and possible before the bot is on the wall. The
   square test needs straight lines, so it waits for the planner.
5. **Jobs** — SD, chunked upload, `JobRunner` with Mural-compatible format, progress, pause/stop.
   First plot from a file produced by Mural's own web UI.
   *Built 2026-11-15, not yet on hardware:* `SdStore`, `JobFormat` (host-tested; reads Mural
   files without Mural's d-line digit loss and refuses garbage instead of moving to 0,0),
   `JobRunner` (dry-run check in slices, progress by distance), `JobRoutes` (streamed multipart
   upload rather than Mural's chunked protocol - the file format is what stays compatible),
   pause/cancel at the end of a millimetre, the Plot tab. The first plot of a Mural file
   waits for hardware.
6. **Planner** — trapezoid + lookahead; compare plot time and quality against phase 5 on the same file.
   *Built 2026-11-15, not yet on hardware:* `Planner` (GRBL-style junction deviation, look-ahead
   over 64 blocks, trapezoids, time slices; 9 host tests that measure speed and acceleration
   from the slices themselves) and `Path` (a task on core 1 feeding both belts with 5 ms
   `moveTimed()` slices in lockstep). Mural's 1 mm stop-and-go is gone from jobs. Open: the
   comparison on a wall.
   *2026-11-16:* pause/cancel brake at once (`stopSoon()`, 3 more host tests; resume replays
   what was cut off). The Jacobian belt-speed limit was measured instead of built: a belt runs
   at most 1.10x the pen's speed (d = 1 m, at the edge), 1.05x at 2-3 m - not worth a limiter.
7. **Own SVG pipeline** in the Jobs tab, with preview and time estimate.
   *Built 2026-11-15:* `web/src/worker/` (CLAUDE.md, "SVG -> job"), 14 node tests, the converter
   card in the Jobs tab. Mural's worker turned out to be GPL (and its one-line engine AGPL),
   so it was only the map, not a source. *2026-11-16:* hidden-line removal
   (`occlude.js`) and photos as squiggle rows (`raster.js`), 18 node tests in all. Open: a check
   against the same SVG through Mural's UI on the wall; a TSP one-line mode for photos (§5).
8. **Polish** — checkpoint/resume after power loss, first-flash page, README, release.
   *2026-11-16:* checkpoint and continue built (`Checkpoint`, `/plot/continue`, the card in the
   Jobs tab, the mock). Taken at pen lifts, where the path has run dry - the only moments the
   file offset, the distance and the position agree; at most every 10 s, so resuming redraws at
   most that much. Release v0.1.0 out, flashing page live.

**Release and first flash — requested 2026-11-15, not urgent, not to be forgotten.** The house
pipeline is already in the repository (from DoorOpener): `release.yml` builds both images on
every push to `main` (edge pre-release, running since the first push) and on a `v*` tag (stable
release + the GitHub Pages flashing page in `docs/`). What is still to do:
- GitHub settings, which the repository cannot carry (xiao-esp32s3-project skill,
  `references/github-setup.md`): **Pages source = GitHub Actions**, and on the `github-pages`
  environment a **deployment rule for `v*` tags** — without it the first stable release
  publishes and then fails at deploy-pages.
- ~~`docs/index.html` rewritten for the plotter~~, and the README with it (2026-11-15).
- ~~`scripts/web_tools_manifest.py` against `partitions.csv`~~: it reads app0 (0x10000) and
  spiffs (0x610000) from the table; bootloader 0x0, table 0x8000, boot_app0 0xe000 are the S3's.
- Left: the two GitHub settings above (by hand), then tag **`v0.1.0`** and open the flashing
  page in a browser against a blank board - the first own board, since there is no breadboard
  phase.

In parallel with phases 2–6, if board (B) is chosen: **KiCad board** per §0.2 — schematic,
review, layout, JLCPCB order. It replaces the breadboard rig when it arrives; the only firmware
change should be `Board.h`.

---

## 4. Licence

Mural is **CC BY-NC 4.0** (the whole repo, code included). Your projects use **CC BY-NC-SA**. An
adaptation of Mural's model and code may be shared non-commercially with attribution, so this
fits; put the attribution ("kinematic model and mechanics after nikivanov/mural, CC BY-NC 4.0") in
the README and in the header of `Kinematics.*`. (Not legal advice.)

---

## 5. Suggestions beyond the port

- **Self-calibration from the IMU.** Visit a handful of points across the area, compare the measured
  tilt with the model's, fit d and the pulley diameter — replaces the tape measure and the drawn test
  square for most of the error budget in §0.3.
- **Sensorless retract (StallGuard).** Retract both belts until the driver reports a stall instead
  of watching the stop screw — the first step towards "hang it up, press one button".
- **Wall-position sanity check.** After homing, a two-second wiggle that measures belt tension via
  StallGuard's SG_RESULT: detects a belt that slipped off the pulley before the plot starts.
- **Live preview from the device.** The Plot tab draws the actual position stream (`/currentState`
  polled at ~4 Hz) over the job preview — makes a lost step visible while it happens.
- **Raster images.** ~~Squiggle~~ built 2026-11-16 (phase 7). Still open: a TSP-art one-line mode
  and a vectoriser for line art - Mural's use potrace and an AGPL engine, so own code or another
  licence-compatible library.
- ~~**Speed vs. γ.**~~ Measured 2026-11-16: belts run at most 10 % faster than the pen (phase 6
  note); no Jacobian limit needed.
- **Mock that moves.** `server.js` simulates a running job (progress, position along the path), so
  the Plot tab can be built without a wall.

---

## 6. Open questions (answers change the work)

Settled 2026-11-12: repository `FranzKugler/Scribbler` (public — devices fetch release assets
without credentials, and the first-flash page needs Pages); OLED is part of the build.

1. **Board** — (A) or (B), see §0. Leaning towards (B); the breadboard rig makes the choice
   non-blocking for the firmware.
2. **Driver** — TMC2209-LA / TMC2226-SA over UART, or TMC2240 over SPI/UART (§0.4); decided by
   JLCPCB stock and price when the schematic starts.
3. **Motor voltage** — 15 V or 20 V from PD (20 V: more torque at speed; 15 V: works with more
   chargers). Decides the CH224K resistor and the capacitor voltage ratings (≥ 35 V either way).
4. **Setup portal** — own portal (house default) assumed. **UI languages** — de + en assumed.

---

## 7. Pen changer (phase 8)

Four pens on a rotating magazine instead of Mural's single fixed holder, so a job can draw in
colour. Pens are 9,5–10 mm shafts, 90 or 130 mm long; the long ones stand out of the back of the
bot, which is allowed and is what makes the whole layout hard. Both steppers stay exactly where
Mural has them.

The geometry is held in [hardware/scad](hardware/scad) as a collision model that prints a pass /
fail report for every clearance that matters; see its README. Nothing below is a drawing — the
numbers are the ones that model is built from and checks.

### 7.1 Why the pen has to drop below the pulley axes

Mural's pen sits exactly at the midpoint of the two pulley axes, and `Kinematics` is written that
way. The working station of a magazine has to come back to that same point every time, and that
point lies in the middle of the 47 mm gap between the two motor bodies. Any circle through it
either stays inside the gap — which caps the pitch radius at about 17 mm, too small to leave a
core for the index drive — or drives the other three pens straight through a motor on the way
round. The collision model reports −10,9 mm of interference for a 35 mm pitch radius on the axis
line.

Dropping the pen 40 mm puts the whole magazine below the motors, with 18,2 mm to spare. In the
firmware that is `Kinematics::Geometry::penBelowAxes`, which enters the model in one place:

```cpp
_dp = q + geometry.penBelowAxes;   // pen up to the belt tangent line
```

`_dm` runs from the tangent line down to the centre of mass and `torque()` balances about that
same line, so neither knows where the pen is. The default stays 0, which is what
`scripts/kinematics_reference.py` generates and what `test_pen_drop_default_is_identical` pins
bit for bit. Two further host tests cover the dropped case against properties that hold without
a reference: level on the centre line, mirror pairs mirrored, tilt keeping its sign and never
growing, both belts shortening by between 0 and 1,25 × the drop (measured worst case 1,07 ×).

**Open:** `penBelowAxes` is not a setting yet. It becomes one with the changer, alongside the
pen count and the station offsets, and `Plotter::geometry()` then fills it from `Settings`.

### 7.2 The magazine

One printed part: two end discs joined by the pen sleeves, a central hub and four webs, printed
standing on its axis. Grown from features rather than cut from a solid disc — a full disc would
be 45 g each, and this part hangs 76,5 mm below the pulley axes.

| | |
|---|---|
| Pitch radius / stations | 36,5 mm, 4 at 90° |
| Outer radius | 44,2 mm (pitch + sleeve/2), inside the ±44,75 belt corridor |
| Discs | 6 mm, at depth 4…10 and 42,5…48,5 |
| Guide bore | 10,4 mm nominal; print the fit gauge in `magazine.scad` first |
| Rear disc | closed rim, 6 mm wide, as the track for three 623ZZ rollers |
| Hub | ⌀12 between the discs, stepped to ⌀7 behind them for the Geneva wheel |
| Magnets | 5 × 3 at radius 22 in the rear disc, one per station, one reversed |

Station 0 is the working station at the top of the pitch circle. **Station 2, at the bottom, is
the change station** — nothing stands behind it, so a pen comes straight out backwards with its
clamped collar. `POST /pen/eject {slot}` turns the wanted slot down there.

The collar sits behind the rear disc, clamped on the pen with a grub screw, and is what sets the
tip's protrusion — that is how 90 and 130 mm pens end up level. It is ⌀24, and that is set by the
return spring, not chosen: the spring has to clear the pen, and the only way to get a soft one
that does is to run it round the **sleeve boss** rather than round the pen (§7.4). The seat for
it is an annulus of ⌀20,4 in the collar's front face, so the face has to reach r 12.

Each rear sleeve therefore carries on 6 mm behind the disc as a ⌀15,4 spigot, with the disc's
boss grown to ⌀22 at its root to make the seat. The spring lives captive over that spigot, so
pulling a pen out backwards leaves it behind and changing a pen re-sets nothing. The spigot is
also 6 mm more of rear guide for the pen, which costs nothing: that depth is already paid for.

**The machine never touches the pen.** It touches an adapter set that varies with the pen and
never with the machine: the ⌀24 collar at the back, and **two guide rings inside the sleeve**,
which are what actually slides. Pens are 9,5 to 10 mm, and a bore that takes the biggest rattles
in the smallest — but that is not what decides it, because 0,9 mm over 48,5 mm of guide is
1,06° and, with the tip standing only 6 mm out in front of the bore, still 0,11 mm at the tip.
What decides it is that a 48,5 mm printed bore held to a sliding fit is the hardest thing on the
drum to print, and the return spring has **1,57 N while the pen is down and 0,41 N for the last
millimetre of the stroke** — that is the whole budget for getting the pen back off the wall. With
rings the fit moves off a 44 cm³ printed part and onto a 0,2 cm³ turned one: print the drum,
measure what the bore came out at, make the rings to it. The bore need not even be straight over
its length, because only two 6 mm bands ever touch it.

The ring sets the bore, not the other way round. Between a ⌀10 pen and the old ⌀10,4 bore a ring
has a **0,15 mm wall**, which is foil — the first draft of this was drawn exactly that way and
its own chamfers ate the whole of it. A ring needs 1,0 mm, so ⌀12 over a ⌀10 pen, so the bore
goes to **12,1**. The sleeve keeps its ⌀15,4 and its wall drops from 2,5 to 1,6 mm, so nothing
outside the sleeve moves. `Ringwand traegt` is the check that was missing.

One thing did move: the rings sweep r 30,5…42,5 where the shafts sweep 31…42, and the roller
brackets' feet reached in to **r 42,2 — 0,2 mm off the shafts already, with nothing checking it**.
The foot is now 12 mm radially instead of 14, which leaves 0,7 mm and still puts 1,5 mm of
material round the ⌀9 post.

POM or PTFE on ABS also takes `MU_PEN` from 0,30 to 0,20, and with it the pen force from 2,05 N
to **2,21 N**. The carrier on its steel rod keeps `MU_ROD` = 0,30; they were one constant and are
now two, because they were never the same sliding pair.

**The mast carries two bushings.** It was a printed ⌀5,4 bore running straight on the ⌀5 tube —
0,4 mm of play over 44 mm. Friction was never the issue (0,9 N·mm at the wheel, 2,1 at the crank
against 147); the play was, and because the rear of the drum is held tightly by the three rollers
all of it came out at the **front** disc, which is the one guiding the working pen's tip.

The mast is a **⌀6 / ⌀3 stainless tube** and the bearings are **flanged plain bushings, 6 × 10,
collar ⌀16 × 2**. A tube, so the index servo's lead still runs inside it; stainless, so the
journal is the bought part's finish rather than a print. Play goes to about 0,03 mm, and the
tube is 2,2 × stiffer in bending than the ⌀5 it replaces.

Two consequences, both in the model:

- **`HUB_OD` goes from 12 to 20.** A ⌀10 seat in a ⌀12 hub leaves 1 mm of wall, and the ⌀16
  collar needs more face than that anyway. 20 gives 5 mm of wall round the seat and 1,7 mm round
  the collar's counterbore. Nothing objects — the pens are at r 31, and the cone up to the
  Geneva wheel gets shallower rather than steeper.
- **Both collars sit recessed**, facing each other, each on its own ⌀16,6 × 2 counterbore. Proud
  at the front they would be at y 4…6, which is inside the chassis plate; proud at the back
  there is no face at all to bear on, because the hub does not end there — it runs straight on
  into the support cone and the wheel. The chassis's mast root shrinks to a token 0,5 mm of boss
  on its 3 mm of plate.

That last sentence used to end *"which is enough: the mast is held again by the core bracket's
clamp, so it is a beam on two supports and not a cantilever"*, and it was wrong in a way that
hid two defects for nine days. The bracket's clamp holds the mast **to the bracket** — and the
bracket is held by nothing else. §7.16 is what came of asking what the foot actually carries.

The bore is ⌀4, not ⌀3: three 28 AWG cores pack into a circumscribed 2,80 mm, which a ⌀3 bore
cleared by 0,199 mm. True as a drawing and useless as a job, because they have to be pulled
83 mm through it. No connector passes either bore, so the lead is threaded bare and crimped
afterwards.

**That ⌀22 seat is a flange on the rear face, 1,5 mm of the disc's 6 and no more.** The rear
disc's rim is the rollers' track, and the track is what fixes `PLATE_R` = `CAR_R + SLEEVE_OD/2`:
everything the disc carries is flush with it, deliberately. ⌀22 at `CAR_R` reaches r 47,5, which
is 3,3 mm *past* the track, so any of it that is not behind the bearings sweeps them off their
pins once per station. Drawn through the whole plate — as it was until 2026-11-23 — it did
exactly that. The bearing therefore sits at the front of the track, its front face flush with
the disc's, with 1,5 mm to the belt plane in front of it and 0,5 mm to the flange behind it.
`Laufbahn frei vom Federsitz` and `Laufbahn frei von den Huelsenbunden` hold both ends of it.

**The Geneva wheel is part of the drum.** It was its own print on a ⌀7 stub with a flat;
integrating it drops that joint, which was the weakest link in the index path, makes the angular
relation between the slots and the stations geometry instead of assembly, and frees the bore —
without a stub through the wheel the only thing inside the slot bottoms is the mast's clearance,
which took `Schlitzgrund frei von der Nabe` from 1,06 mm to 1,56. The price is the only overhang
on a part whose whole strategy is that nothing overhangs: a ⌀22 wheel on a ⌀12 hub is 5 mm of it,
printed standing. A cone from the hub's end out to the wheel's front face turns that into **32°
from the vertical**. There is room for the cone because the crank's *arm* lies behind the wheel,
at y 63…69 — in front of the wheel only the pin reaches, and it stops at the wheel's own front
face. `geneva.scad PART="wheel"` still exports the bare wheel for the test pair.

### 7.3 The index drive, in the core

The pen shafts sweep the ring r = 31…42 round the magazine axis at every angle and over their
whole length. Nothing fixed may live there. That leaves two places for a drive: outside the ring,
or inside the core it encloses — and the core costs no depth, because the pens have already paid
for it.

4-slot Geneva, part of the drum, crank beside it on the servo:

| | |
|---|---|
| Slots / step | 4, one crank turn per station — `GEN_N = PEN_COUNT` |
| Wheel radius R | 11,0 mm (where the pin enters) |
| Centre distance a | `R / cos(180/n)` = 15,56 mm |
| Crank radius r | `R · tan(180/n)` = 11,0 mm, pin ⌀3 steel |
| Locking disc | 6,5 mm, relief cut by the wheel's own swept path, not to a formula |
| Largest crank radius | 27,0 mm, against 31 mm of free core |
| Crank speed | 30–40 min⁻¹ — the wheel's peak acceleration goes with ω² |
| One change | ≈ 2 s |

**Both of those formulas were written as their n = 4 coincidence until 2026-11-23**, as `R·√2`
and `R`, which are equal to them only at 45°. So were the slot's inner end (`a − R` instead of
`a − r`) and the check that holds neighbouring collars apart (`CAR_R·√2`). Four separate places
with the station count baked in as a number, and the consequence was not a wrong part — at four
stations all four are right — but that the model could not be *asked* a question about the
station count. Turning `PEN_COUNT` up produced one failing row, and that row was the broken
formula rather than the real limit. All four now carry `PEN_COUNT`, and two checks were added
that nothing had ever needed: `Federsitze frei voneinander` and `Arme getrennt an der Nabe`.

What the model says now, at the dimensions as drawn:

| n | chord between stations | collar gap (⌀24) | arms at the hub | peak ω ratio | worst case |
|---|---|---|---|---|---|
| 4 | 51,6 | 27,6 | +5,1 | 2,414 | 2 steps |
| 5 | 42,9 | 18,9 | +2,3 | 1,426 | 2 steps |
| 6 | 36,5 | 12,5 | +1,0 | 1,000 | 3 steps |
| 7 | 31,7 | 7,7 | **−0,3** | 0,766 | 3 steps |
| 8 | 27,9 | 3,9 | −1,4 | 0,620 | 4 steps |
| 9 | 25,0 | **−0,0** | −2,2 | 0,520 | 4 steps |

The hard limit is **eight**, and it is the ⌀24 collars; nine misses by 0,03 mm. From seven on the
two discs' 9 mm arms merge at the ⌀20 hub, which is not a failure but turns the inner part of
each disc into a solid annulus — and a solid disc is what the spoked one was drawn to avoid,
at 90 g.

And the index drive gets **easier** with more slots, not harder: its radial appetite is
`R · tan(45° + 90°/n) + 3 ≤ 31`, whose factor falls from 2,414 at n = 4 to 1,732 at n = 6, and
the peak speed ratio `sin θ/(1 − sin θ)` falls from 2,414 to 1,0 while the engagement lasts a
third longer. At four slots `GEN_R = 11` uses 98 % of the room there is; at six the usable
window for it is 6,9…15,6 mm. **Four is the tightest this drive ever is.** Time is not an
argument either — a change would cost 1,0 s instead of 0,7. What six stations cost is mass, and
that is in §7.7.

The driver has two levels and that is not decoration: the arm carrying the pin is far wider than
a slot, so it lies in its own plane behind the wheel and only the pin stands up into the wheel's
plane; the locking boss is the part that shares the plane.

Behind it, all inside ⌀62: the crank on an FS90R's horn, the servo on a bracket clamped to the
rear end of the mast, and a finger on that bracket holding the hall sensor 1,5 mm in front of the
magnets.

**The mast carries nothing.** A thin steel tube cantilevered 86 mm from the front shell deflects
over a millimetre under the crank's reaction at 100 min⁻¹ and the wheel jumps out of mesh. Three
623ZZ rollers on the rear disc's rim take that load — radius 49,2, outside the pen ring, behind
the belt plane where width is free. The mast locates and nothing more; the servo lead runs inside
it to the front.

### 7.4 The plunger

What presses the working pen on the wall. It moves along y and nothing else, and that is the
whole reason it works where a lever did not.

**The constraint.** The ring the pen shafts sweep, r = 31…42 about the magazine axis, is
forbidden to anything fixed at every angle *and* every depth, because a 130 mm tail is in it all
the way back. A lever reaching in to the pen must therefore swing out of that ring before the
magazine may index, which forces its axis along z — and an MG90S standing on a z axis is 31 mm
tall, so it goes either into the right motor or into the core, where the index servo already is.

An axial plunger never enters the ring. The collar is ⌀24 on a ⌀10 pen, so its rear face reaches
out to r 48,5, and the band **r 43…48,5 is collar that is not shaft at any depth**. A pad there
pushes the pen forward and gets out of the way by pulling straight back behind the collars. No
part of it ever crosses the ring.

**Force comes from springs, never from the servo.**

| state | what holds what |
|---|---|
| *zeichnen* | two tension springs pull the carrier forward; the pen stops on the wall; the servo's crank pin idles in 3 mm of lost motion in the carrier's slot |
| *frei* | the servo pulls the carrier 10 mm back, past the retracted collars; the return springs take the pens back; the magazine may index |

How far back the return springs take them is §7.11, and what stops them there is the bayonet on
the drum, built on 2026-11-23 after this chain turned out to end in nothing.

So the pen force does not depend on the standoff, the servo holds nothing for the length of a
job, and **with the carrier back nothing fixed touches any collar at all** — the index drive sees
no friction from the pen lift whatsoever.

#### Why not the cam ring

The obvious alternative was a stationary ring behind the rear disc with an axial cam profile: the
pens' own springs push them *forward*, the ring holds three of them back, a recess at station 0
lets the working one out, and the servo turns the ring a few degrees to lift it. It needs no
clearance inside the shaft ring, because it *is* at the collars' radius. It was the preferred
design until it was costed, and three numbers killed it.

**Friction at the index.** During an index all four collars bear on the ring's land with their
spring force, at radius ≈ 44, and the magazine turns under them. That torque arrives at the crank
multiplied by the Geneva's peak ratio, 1/(√2−1) = 2,414, against the FS90R's 147 N·mm stall:

| pairing | μ | per pen | wheel | crank | |
|---|---|---|---|---|---|
| printed ABS on ABS | 0,45 | 1,5 N | 119 | 287 N·mm | **195 % — no** |
| the same, run in | 0,35 | 1,5 N | 92 | 223 N·mm | **152 % — no** |
| POM or PTFE washer | 0,20 | 1,5 N | 53 | 127 N·mm | 87 %, nothing in hand |
| rolling follower | 0,04 | 3,0 N | 21 | 51 N·mm | fine |

Printed ABS sliding on printed ABS is 0,35…0,45 dry — that is the answer to "how much friction
between ramp and sprung collar". It is also the worst kind of friction for this: layer lines make
it directional, it stick-slips, and it polishes and sheds debris into the one place in the bot
where debris ends up on paper. **The ring only works with four rolling followers**, which means
four bearings, four pins and a boss on every collar.

**The ramp has no room.** With a flat collar face the recess plus its two ramps have to fit
between two stations: 90° less the collar's own ±14,3° on each side leaves 16,5° per ramp, so a
10 mm deep recess climbs at 38,4° and lifting costs 194 N·mm — 110 % of an MG90S. A rolling
follower relaxes it to 23,7° and 40 N·mm, but that is the same four bearings again.

**It makes changing a pen worse.** A ring needs the pen's spring to push *forward*, which means
the spring's far end must sit on something behind the collar that turns with the magazine. That
is a rear spring plate the collar cannot pass, so a pen can no longer simply be pulled out
backwards. Easy pen changes are the point of the whole mechanism.

The plunger has none of this: zero index friction, no ramp, no bearings, and the pen change
stays what it was.

#### As drawn

| | |
|---|---|
| Rail | printed, bolted to two bosses on the chassis at r 54, straight above the magazine axis; carries the rod, both spring anchors and the servo |
| Guide | ⌀6 steel rod; the carrier's only sliding pair, and steel because printed-on-printed here is 0,4 |
| Carrier | 32 mm long, fills the channel so the walls stop it turning on the rod |
| Pad | a flat plate the carrier's own width, hanging from r 50 down to r 43; only r 43…48,5 of it ever touches |
| Drive | **a crank pin in a slot**, not a rack: MG90S on the rail's side, output axis along x, so the crank sweeps in the plane the carrier moves in. The slot is 11,5 mm along the travel and 19 tall, so the pin's radial motion is swallowed and only its axial motion reaches the carrier — a Scotch yoke with lost motion |
| Direction | the servo only ever **pulls back**. Forward is the spring's alone, which is what the lost motion is for |
| Stroke | 10 mm, from pad face y 67 to 77; crank 8,0, pin travel 16 |
| Float | **5 mm forward, 2 mm back** — the band of standoff over which the spring still sets the force (§7.12). Forward comes from the crank: `2·crank − stroke`. Backward is what is left of the slot |
| Servo | MG90S on the rail's side at y 97, output axis along x, body out past the motors |
| Spring | 1 × tension **above the rod**, L0 41, 0,37 N/mm, anchored at y 16, 10 mm extension drawing and 20 free |

**The force chain**, which `scribbler_geometry.scad` prints on every run:

```
Zugfeder 4,20 N zeichnend / 7,90 N frei, Servo 51,4 N*mm (29 % MG90S)
Pad 4,09 N, Rueckholfeder 1,57 N, auf dem Papier 2,21 N
```

**Every number in it is too big by about an order of magnitude** — §7.12, found on 2026-11-23.
The bot is held against the wall by 0,15…0,77 N depending on how far it hangs, and the pen's own
share can never exceed that. The architecture below stands; the springs do not, and the geometry
that follows from them (the rail at r 54, the 10 mm stroke, the 2 mm of float) has to be re-read
once the real forces are known. The ratios in it stay true, which is why it is left as it is
rather than guessed at again.

Both losses come from one place. The pad can only reach the collar outside r 43, so it pushes
9,25 mm off the pen's own axis and 8,25 mm off the carrier's rod; each offset is a couple, the
couple is side load, the side load is friction.

**The carrier's couple is cancelled, and that is what the single spring is for.** Running it on
the centre plane *above* the rod by exactly the amount the pad hangs below it makes the spring's
pull and the pad's push a balanced pair about the rod, and the guide carries almost nothing.
`zug_z()` is defined as `PLU_R - pad_centroid_r()` rather than written out, so the two cannot
drift apart. What is left is only how far the real lines of action sit from the drawn ones —
`PLU_ALIGN_ERR`, 1,5 mm, a guess, and the honest reason the carrier's loss is 3 % and not zero.

Two springs either side of the rod would have cancelled it too, but they would have had to live
outside the rail's side walls, and those walls are what stop the carrier turning. One spring
above the rod keeps the channel clear for the carrier to fill.

The pen's own couple does not cancel — nothing is available on the other side of the pen to
cancel it with — and costs 11 % in its two guides. **μ = 0,30 is an estimate** (ABS on ground
steel, middle of the published range), so check the pen force with a scale before believing the
2,05.

The guide sits at r 54 because that is as close in as it goes: the rail's inner face then clears
the collars' swept ring by 1,5 mm with 1 mm of wall left under the rod.

#### Springs

Neither spring is exotic, but one of them moved the design, so both are specified by what they
have to do rather than by a part number:

| | return spring, 4 off | plunger spring, 1 off |
|---|---|---|
| type | compression, round the sleeve spigot | tension, along the rail above the rod |
| De / Di | 20,4 / 17,6 | ⌀6 |
| L0 | 21 mm | 41 mm |
| rate | 0,165 N/mm | 0,370 N/mm |
| works between | 11,5 mm (drawing) and 18,5 mm | 10 and 20 mm of extension |
| force | 1,57 N / 0,41 N | 4,20 N / 7,90 N |
| **block** | **≤ 5,5 mm** — a requirement, see below | 49 % of L0 extended |

**Both force columns are wrong by about an order of magnitude** — §7.12. The rates and the forces
wait for a pen on a scale; the block length does not, because it is what the plunger's 5 mm of
float has to fit in front of. At the far end of the float the gap round the spigot is
11,5 − 5 = 6,5 mm, so the spring has to go solid shorter than that. At De 20,4 that means **few
thick coils rather than many thin ones** — d = 0,8 with about three active coils is 4,2 mm solid
even at today's 0,165 N/mm, and as the rate comes down the wire gets thinner and the block
shorter still. It costs nothing, but it has to be asked for at order time, which is why
`RET_SOLID` now reads 5,5 as a specification rather than 9,0 as the block of an assumed nine
coils of 1 mm.

**And the collapse of §7.12 does not threaten the tension spring — it argues for it.** The depth
argument above is about `F/k`, not about `F`, and `F/k` is the one thing being kept: the force
comes down by twenty, but so does the rate, because the point of the 5 mm float is that the force
must *not* move across it. At 0,45 N and the ≤ 0,01 N/mm that 5 mm of float wants, a compression
spring would need 45 mm of precompression — a free length 45 mm longer than its working length,
standing behind the carrier. An extension spring has **initial tension**, which is exactly that
behaviour built into the part: most of the force present at zero extension, and only a small rate
on top. A compression spring has no equivalent, and that is now the better half of the reason.

**Why the return spring is not round the pen.** A spring whose bore clears a 10 mm shaft needs
De ≥ 12 with Di ≥ 10,8, so wire ≤ 0,6 mm — and no stock range carries that combination.
Sodemann's De 12,19 family starts at d = 1,70, which gives Di 8,79 (it would not pass over the
pen at all) and rates of 8,5…31,6 N/mm where 0,17 is wanted: two orders of magnitude out. Round
the sleeve boss instead, De 20,4 with d 1,0 and 9 coils gives 0,165 N/mm from an ordinary size,
and it is still concentric with the pen, so it adds no couple of its own.

**Where to buy.** [Sodemann Federn](https://www.sodemann-federn.de/produkte/druckfedern/serie-a-b-pianodraht)
(Pianodraht EN 10270-1, or the Edelstahl 1.4310 range) publishes d, De, Di, L0, block length, max
travel and rate for every item and sells single pieces. Their article numbers encode the size in
**thousandths of an inch**: `C` + De + d + L0 + `M` for Pianodraht or `S` for stainless — so
`C04800811500S` is De 0,480″ = 12,19, d 0,081″ = 2,06, L0 1,500″ = 38,10 mm. That makes the
catalogue searchable by hand once the size is known; their on-site filter is a JavaScript
postback and cannot be driven from a URL. Pick the item whose published rate is nearest, then
re-run the force chain above — ZUG_RATE is the one number that moves, and the pen force follows.
Gutekunst's federnshop.com has the better catalogue but states it does not sell to private
individuals.

None of the sizes above has been ordered or measured. Treat the rates as the specification and
the part numbers as something to look up at order time.

### 7.5 Electronics

Nothing to add. The board already carries a PCA9685 (U8) with four servo headers J4–J7 on LED0–3
and twelve channels spare, and J8 as an analogue index input on GPIO10 = ADC1_CH9, filtered by
R24/C32 with R25 pulling up. The changer uses SERVO1 for the indexer, SERVO2 for the plunger and
J8 for the hall. The analogue input earns its keep: field strength says how centred a station is,
and the reversed magnet makes station 0 absolute.

`src/Board.h` is behind the schematic and still claims GPIO10 is the pen servo — see §7.8.

One thing the plunger does ask of the firmware, and it is free: the servo is unloaded in both
end positions, so it can be **de-energised** once it has arrived rather than held. Only the
10 mm of travel needs current, which also keeps an MG90S from cooking through a long job.

### 7.6 The chassis

There is no clamshell. Everything hangs off **one plate in the x/z plane at the very front**,
y = 2…5, and that is a consequence of the belts rather than a style: the band y = 0…6 is the only
depth free across the whole width — the belts near the bot are at y > 35, the pulleys start at 27,
the motors at 50 — so a plate there may be as wide as Mural's shell and never meet one. Anything
further back has to stay inside x = ±44,75 above the pulley axes, which cannot reach the motors.

The depth budget at the front is the tightest part of the bot: 0…2 the three wall pads, 2…5 the
plate, 5…6 clearance, 6… the magazine's front disc. That is what pushed `PEN_LIFT` from 5 to 7 —
a retracted tip has to clear the back of the plate, and only the working pen ever comes in front
of it.

The plate's lower lobe is a spider — hub, four arms, rim — like the magazine's discs, and for the
same reason. The arm that points at station 0 carries the working pen's hole, so the one opening
that has to line up with the magazine sits on solid material. The rim at r = 50 carries the three
roller posts. Above the lobe a spine runs up to the motor wings (x = ±66, enough for the NEMA 17's
mounting holes) and on to the board bay.

Solid it would be 61 g; as drawn, 27,5 g at 35 % infill. It prints face down with no support.

Not drawn yet: cut-outs for USB, the card and the display, because where those sit on the board
has not been looked at; and no lid.

### 7.7 Mass and what it does to the model

Computed from the printed volumes as drawn, not estimated: ABS at 35 % infill, which comes to an
effective 0,47 g/cm³ once walls and solid layers are counted. z = 0 is the line of the pulley
axes. Re-run `scripts/` → the budget in `hardware/scad/README.md` whenever a part changes.
Measured again on 2026-11-23, after the mast grew to ⌀6 and the board became a rectangle.

| | g | z |
|---|---|---|
| 2 × NEMA 17 17HS08 | 280 | 0 |
| 4 pens | 60 | −76,5 |
| board + OLED | 38 | −97 |
| 2 × GT2 pulley | 30 | 0 |
| screws, wiring | 25 | −20 |
| magazine | 22,9 | −76,5 |
| chassis | 20,0 | −17,4 |
| plunger: rail, carrier, rod, spring, MG90S | 44,0 | −18 |
| core: mast, bracket, wheel, crank, FS90R | 19,8 | −84 |
| 4 return springs | 13,5 | −76,5 |
| 3 rollers 623ZZ + brackets | 12,7 | −76,5 |
| 4 collars | 4,6 | −76,5 |
| 8 guide rings (POM) | 2,2 | −76,5 |
| **total** | **573** | **−27,7** |

The board's height is the **outline's own centroid**, not a weighed part: it has not been laid
out, so −97 says where the copper is, not where the components are. It is the one row in the
table that could still move by 10 mm, and at 38 g that is 0,7 mm of `axesToCenterOfMass`.

| | Mural | with the changer |
|---|---|---|
| `massKg` | 0,55 | **0,573** |
| `axesToCenterOfMass` | 10 mm | **27,7 mm** |
| `penBelowAxes` | 0 | 40 mm |
| `midPulleyToWall` | 41 | 41, unchanged |
| `pulleyAxisDistance` | 89,50 | 89,50, unchanged |
| Height | 146 mm | ≈ 181 mm, all of it downwards |
| Width / depth | 170 / 79 mm | 132 / 118 mm |

The bot comes out **4 % heavier than Mural's** and hangs considerably more stably, which was not
the expectation. Mural's two-shell enclosure is heavier than this chassis by about as much as the
magazine, its pens and the plunger weigh together. Printed parts are **65 g of the 573**.

Depth is the one figure that got worse: 118 mm against Mural's 79, and the plunger's rail is what
sets it. It is a 20 × 14 mm rail at x ≈ 0, so it adds nothing to the silhouette the belts see,
and the pens' own 130 mm tails are still the deepest thing on the bot. But it is 40 mm more
structure than Mural has, and it is the price of keeping the lift off the servo.

Width is now set by the **chassis**, not by the board: 132 against the board's 120. That is new —
the ring board was ⌀144 and stuck 6 mm out past the plate on each side.

**The centre of mass depends on how many pens are loaded.** Empty, the bot is 0,492 kg with the
centre of mass 19,7 mm down. Full, it is 0,573 kg and 27,7 mm. That is an **8,0 mm swing** in a
quantity the tilt model uses, so either the magazine always runs full (blanks in the unused slots,
which is the cheap answer) or `axesToCenterOfMass` has to follow the loadout. Decide before
calibrating, because calibrating with three pens and plotting with four puts the error straight
into γ.

**What a fifth or sixth station would cost**, asked of the model on 2026-11-23 once the four
hidden fours were out of it (§7.3): about 20 g per station — pen 15, return spring 3,4, collar
1,15, two guide rings 0,6 — plus some 2,5 g of drum, all of it at −76,5. Six pens would be 618 g
with the centre of mass 31 mm down, so the bot would hang *better*, and pay with 8 % more belt
tension, pad force and belt stretch. The geometric limit is **eight**, set by the ⌀24 collars:
at nine the chord between neighbouring stations is 24,97 mm and they foul. The arms of the two
discs merge at the hub from seven on. Nothing else binds — see §7.3 for why the index drive gets
easier rather than harder.

The pulley in `hardware/stl` is not Mural's — ⌀20 hub, 22 mm long against Mural's ⌀13 and 14 mm.
Same pitch circle, so `pulleyDiameter` is untouched, but the motor's mounting face moves from 51
to 50 mm so the part clears it. Its hub then grips only 3,6 mm of a 19,6 mm shaft; one grub screw
reaches the shaft, the other does not.

### 7.8 Left to build

- **Hardware:** the motor carrier for the taller pulley, and the board's cut-outs once its
  connector positions are known. The index servo's lead now has a route and the board's
  connector has to come to the end of it — r 45,2 at the magazine's own height, +x side (§7.16). Drawn and exporting, eleven parts: chassis, magazine and its
  fit gauge, Geneva wheel and crank (the test pair; the working wheel is part of the drum),
  core bracket, collar, roller bracket, plunger rail and carrier, and the POM guide ring.
- **Re-do the plunger's force chain** — §7.12, and the one row the clearance report marks OFFEN.
  The pen is drawn pressing with 2,21 N where the belts hold the whole bot on the wall with
  0,15…0,77 N. Both springs come down by about an order of magnitude and the plunger's rate with
  them; measure a real pen on a scale first.
- **A detent for the bayonet** (§7.11).
- **Cut-outs in the shell** for the card slot and the display (§7.14), once the board is laid out. The lugs and the notches are drawn and exporting; what
  keeps the collar from turning back out of them is not.
- **Order and measure the springs** (§7.4). Both are specified by rate rather than by part
  number, and the pen force of 2,05 N is a calculation with an assumed μ in it. A kitchen scale
  against the pen settles it; `ZUG_RATE` is the number that then moves.
- **Lay the board out** (§7.9): 132 × 108 with a ⌀93 hole, the USB-C socket at the bottom on
  x = 0 and the XIAO in a bottom corner. Both rectangular KiCad projects, 85 × 60 and 80 × 80,
  are superseded by it and neither is ordered. The geometry model has the outline, the five M2,5
  mounting points on r 48 and the three holes the roller posts come through; the layout itself is
  from scratch. Keep the PCA9685 — there is no spare GPIO without it — and drop two of the four
  servo connectors.
- **Decide the station count before the drum is printed.** The Geneva wheel is part of the drum
  now, so four is committed at print time; going to six later costs the drum and the crank, two
  prints and about 50 g of ABS. §7.3 has what it would cost and §7.7 what it would weigh.
- **The motor carrier** carries two things besides the motor: the belt idler (§7.10) and the
  chute that leads the slack run outboard past the magazine.
- **Board.h:** four PCA9685 channels instead of `SERVO_PWM`, `PEN_INDEX` on GPIO10 as an ADC input,
  and `Pen.cpp` off LEDC onto the PCA9685. Today the firmware would drive PWM into C32 and
  trample the hall input.
- **Firmware:** `penBelowAxes`, the pen count and the station offsets as settings; a `Changer`
  module owning the index state machine and the hall; `/pen/select`, `/pen/eject`, `/pen/forget`;
  the job format needs a pen-select line (a new line type, so older parsers skip it — §"Job
  format" in CLAUDE.md); the Jobs tab needs to emit it per colour.

### 7.9 Where the power cable goes out

Found on 2026-11-23, by drawing the board into the model instead of only checking its outline.

The board is the bot's power inlet: USB-C PD in through J1, negotiated by the CH224A. There is no
second supply, so the cable is attached the whole time the bot runs — it is not a flashing lead.

**It has to leave on x = 0.** A cable is heavy enough to matter. The bot rights itself with
`massKg · g · (axesToCenterOfMass + q)` = 0,574 · 9,81 · 21,2 mm = **119 N·mm** per unit of
sin γ. A free tail of 25 g pulling down at x = 55 mm is 13,5 N·mm of roll, which is 6,5° of tilt
and 4,9 mm of error at the pen. And it is not a constant that could be calibrated away: how much
cable hangs free changes as the bot travels across the wall, so the error moves with the drawing.
Down is also the only direction that needs nothing to hold it there — a cable hangs straight down
by itself, so gravity keeps it on x = 0 for free.

**And straight down from where the board is today does not work.** The board sits at z 25…85 with
its USB-C edge at the bottom, which is what the layout was drawn for. A cable leaving there runs
down the line x = 0, and the carousel is centred on x = 0 too: the collars sweep a circle of
r 48,5 about (0, −76,5), so the cable meets it at z = −28 and is inside it by 51 mm — it would be
wound onto the pens at the first index. That was `USB-Kabel frei vom Karussell`, the one row the
report marks OFFEN, at −51 mm against the 2 mm it needs.

**Resolved on 2026-11-23: the board moved down around the carousel.** Not a rectangle above the
motors but a plate with a ⌀ 93 hole in it, hung round the drum and bolted at five points onto the
chassis lobe’s rim. The USB socket sits at the bottom of it on x = 0, facing down, 12,5 mm below
the lowest thing the carousel sweeps — so the cable leaves downwards on the centre line and hangs
there by itself. No channel, no pigtail, no counterweight.

It also pays twice over: 38 g move from z +55 to below the magazine, which takes
`axesToCenterOfMass` from 17,6 to **27,7 mm** and the righting moment up by **57 %**, and the
chassis loses the 60 mm of plate it carried above the motors — `CHASSIS_TOP` goes from 88 to 40,
with the third wall pad moving down to z 32.

**And the outline is a rectangle, not a ring.** Drawn as a C of varying width first, because the
carousel is round and so is the lobe it bolts to. That was the wrong instinct, for three reasons,
and the first is the one that decides it:

* **JLC bills the bounding box, not the copper.** The C was ⌀ 144 and 125,7 tall: 18 100 mm² of
  order area carrying 7 373 mm² of board. The rectangle is 132 × 108 = 14 256 carrying 7 174 —
  **21 % less billed area for the same copper**. The board was never the cheap part of this bot
  — that is the components and the assembly — so outline is the one lever on it that is free.
* **The corners are where a rectangle has material and a ring has none.** The XIAO is
  21,1 × 17,8 and it is the biggest single footprint on the board. On the ring it fitted only at
  the bottom on x = 0, which is exactly where the USB socket has to be, and it was what forced
  the ring to 25,5 mm wide down there. In a corner it sits with 12,3 mm to the hole, and the
  bottom band then only has to carry the socket: 17,5 mm instead of 25,5.
* **A C routes badly.** Every net that has to cross from one side to the other goes the long way
  round, and the two ends of the C carry nothing.

| | ring (C) | rectangle |
|---|---|---|
| outline | ⌀ 144, open ±30° at the top | 132 × 108, R5 corners |
| order area | 18 100 mm² | **14 256 mm²** |
| copper | 7 373 mm² | 7 174 mm² (needed ≈ 4 750) |
| bottom band on x = 0 | 25,5 mm | 17,5 mm |
| bot’s width | 144 mm — the board stuck out past the plate | 132 mm — flush with the plate |
| bot’s lower edge | z −148,5 | z −140,5 |

132 and not 120: that is exactly `CHASSIS_X_WING`, where the chassis already reaches, so the last
12 mm of width cost nothing in silhouette and 1 296 mm² in order area. They buy 1 300 mm² of
copper and, more to the point, they buy it **in the corners**, which is where a routing problem
is solved.

The ears the C had at the top went with it, and they cost nothing, because what the opening
between them was avoiding is not above them: **the plunger rail starts at r 50 and the motor
bodies stop at z −21**, so a straight top edge at z = CAR_Z + 44 passes under both, with 6 and
11,4 mm to spare. It needs no notch for either, which is what lets the top edge run straight out
to x = ±66. Three new rows say so, and a fourth says why the outline is free in x/z at all:
**the board’s plane is 28 mm in front of the belt plane.** That is the real reason this plate may
be 132 mm wide at a height where the slack belt is falling past at x = ±60.

The hole reaches 2,5 mm past the top edge, so the board is a U rather than a closed annulus.
That costs nothing: nothing needs the material above the carousel, and the two arms of the U
meet round the bottom, where every part is.

What it may not do is grow past 132: beyond `CHASSIS_X_WING` the board would start setting the
bot’s width again, which is what the C did wrong.

The three ways out that were on the table before, kept because the reasoning is what chose the
ring:

| | What it costs | What it gives |
|---|---|---|
| **a) Flip the board** — `BOARD_FLIP = -1` | one constant; the plug adds ~30 mm above z = 85, and the cable has to be led away by something that holds it on x = 0 | nothing else changes; the card slot moves to the top, where it is easier to reach; 42 mm of clearance to the belt corridor |
| **b) Panel-mount USB-C at the bottom** | one bought pigtail and an internal lead; the bot grows ~12 mm; an extra connector in the PD path | the cable leaves dead centre at the bottom and hangs by itself; the board does not move |
| **c) Move the board below the magazine** | the bot grows ~65 mm downwards, to ~275 mm overall, and the chassis needs a spine down to the bay | the cable leaves dead centre with nothing added to the PD path, and ~40 g move to z ≈ −160, which takes `axesToCenterOfMass` from 17,6 mm to roughly 35 mm — the bot hangs about twice as firmly |

Clipping the cable out to one side and then down is what the roll number above rules out, however
convenient it looks.

For (b): the extension has to carry **CC1 and CC2**, or the CH224A never negotiates and the bot
gets 5 V at whatever the host allows. A charge-only or USB-2.0-only pigtail will not do.

For (c) the mass figure is an estimate — the board has not been weighed, and §7.7's budget should
be re-run from the real part rather than from 40 g.

### 7.10 The belt, and the two bearings it needs

**It is one belt, not two.** Both ends are anchored at the wall, it comes down to the bot, round
one pulley, hangs in a slack U underneath, and goes back up round the other to its own anchor.
That one fact decides a lot, and it was nowhere in writing until 2026-11-23.

**The run after each pulley is the slack side.** It carries nothing; it just falls. So the belt
leaves the pulley the moment its tension goes, and the engaged arc is whatever the geometry
gives — for a belt falling on the outboard side that is `90° − α`, where α is the belt's
elevation:

| pen in the area | α | wrap, no idler | wrap, idler inboard |
|---|---|---|---|
| top right (shallowest left belt) | 18° | 72° — 3,2 teeth | 108° — 4,8 teeth |
| middle | 50° | 40° — 1,8 teeth | 140° — 6,2 teeth |
| bottom left (steepest) | 80° | **10° — 0,4 teeth** | 170° — 7,6 teeth |

Half a tooth of sixteen. The belt would ratchet and climb its flanges. **One 623ZZ per pulley** —
the same bearing as the magazine's three rollers, so no new part number — placed **inboard of the
pulley and level with its axis**, at a centre distance of **10,85 mm**. That is Mural's own
spacing, measured out of its STEP, and it puts the bearing's surface 0,11 mm inside where the
belt's back wants to be: a pressure roller with a little preload, not a loose guide. It holds the
belt in mesh round the bottom of the pulley as far as the idler.

#### Where the slack run falls

The idler may stay where the wrap is best, because **the run after the pulley is slack** — there
is nothing in it but its own weight. A plain chute on the motor carrier catches it and lets it
slide outboard past the magazine before it hangs free. It has to be steeper than about 27° for a
limp belt to slide; as drawn it is 55,9°, delivering the belt to |x| = 60 by z = −30, which
clears the collar circle by 10,8 mm and the worst roller bracket corner by 2,6.

What follows is the geometry that made that necessary, and it is why the chute exists:

The trade is monotone. The further round the idler sits, the more wrap it buys — and the further
**inboard** the belt then falls, because the fall leaves tangentially at the idler's side of the
pulley. With the idler at the pulley's axis height the fall is at

```
|x| = AXIS_DX/2 − PULLEY_D/2 = 39,7 mm
```

and the rear disc's radius is 44,2. The run is **4,5 mm inside the disc**, and in depth the belt
reaches y = 44 while the disc starts at 42,5 — 1,5 mm of overlap. Falling freely it would rub.

Mural never met this, because Mural has no magazine under its pulleys. The levers, none chosen:

| | what it costs |
|---|---|
| **Idler further round, fall outboard** at \|x\| 49,8 — clears the disc by 5,6 and the collar circle by 1,3 | the wrap goes back to 10…72°, which is what the idler was for |
| **Idler at the bottom**, fall at \|x\| 44,75 — clears the disc by 0,55 | wrap 18…80°, no better than nothing at the shallow end |
| **Rear disc back to y ≥ 45** | it is 6 mm thick and the motor face is at 50; the rim has to carry a 4 mm bearing and a 1,5 mm spring flange, so 6 is already the minimum |
| **A 3 mm belt** — y 39,5…42,5, so the disc clears at 42,5 | halves the belt, changes the pulleys and the idlers, and departs from Mural |

None of those was needed in the end: the belt is slack, so it does not have to fall where it
leaves. `Gurtfall frei vom Bundkreis`, `Gurtfall frei von den Rollenboecken` and `Gurtrutsche
steil genug` hold the chute's path. The chute itself is drawn with the motor carrier (§7.8).

### 7.11 What holds a pen back, and what a pen change then is

Found on 2026-11-23 by being asked the question: **nothing did.** The return spring pushes a pen
backwards, its reaction is on the rear disc, and the only thing that would stop the pen is a face
behind the collar. There was none. The spring simply ran out of push at its own free length,
2,5 mm further back than the model assumed — by which point the rear guide ring had left its
spigot (−1,0 mm of engagement instead of +1,5) and the plunger's standoff was 0,5 mm instead of
the 3 that keep its pad off the collars while the magazine indexes.

**Built: two bayonet lugs per station, on the drum.** A post stands back from the rear disc
beside each pen and hooks inwards over where the collar's rim will be. The collar has two
matching notches. Push the cartridge in, turn it a quarter, and the return spring seats the
collar on the two shoes; that is the retracted position, and it is a face now rather than an
assumption.

| | |
|---|---|
| lugs per station | 2, opposite each other, so the collar is loaded symmetrically |
| post | 4 × 3 mm, tangentially beside the pen at 15 mm, from y 50 to 74 |
| shoe | reaches in to r 9 from the pen's axis — 3 mm of bearing on a ⌀24 collar |
| notch in the collar | 5 mm wide, down to r 8,5, through its whole width |
| what it costs the index drive | **nothing**: it turns with the collars |
| what it costs in mass | +1,4 g on the drum, −0,9 g over the four collars |

**Why lugs and not one plate on the drum**, which is what was recommended before it was drawn: a
part that has to both *pass* and *hold* a ⌀24 collar at r 36,5 needs material inside r 24,5 or
outside r 48,5 — otherwise the opening that lets the collar through cuts the annulus into four
separate arcs. Inside is the index servo, which reaches r 27,8. Outside there are 1,5 mm to the
plunger rail. Neither is enough, and it is a nice example of a part being impossible for a reason
that has nothing to do with any of the clearances it would have had. Two lugs per station have no
such problem: each is rooted in the rear disc and nothing has to close around anything.

**Why tangentially beside the pen and not radially.** Radially inwards is the crank's quadrant;
radially outwards is the band r 43…48,5 that the plunger's pad works in, and the pad has to reach
the collar at station 0 without ever meeting a lug. Tangentially the lugs are clear of both — at
r 41,6 against the pad's 43 — and clear of the return spring, because they start outside r 13.

**The collar lost its grub-screw boss over this.** The boss stood 15,5 mm off the pen's axis
tangentially, which is exactly where a post has to be. Seven millimetres of wall round a ⌀10 bore
taps M3 perfectly well without one, so the screw moved inside the disc — and the collar's swept
ring came in from r 44,3 to its own ⌀24 as a bonus. Its slit and screw sit at 45°, so that
neither shoe ever bears on a split face.

**Why the fixed ring was not built**, for the record, because the reasoning is what chose the
lugs. It is not the cam ring of §7.4 — that one carried the full pen force of four pens and cost
223…287 N·mm at the crank. A pure back stop carries only the preload it is given, and at half a
millimetre of spring that is 8 % of the FS90R. What killed it is support, not friction: at the
collars' radius a *fixed* ring cannot be held from the inside, because the pens' own tails sweep
r 31…42 at that depth, so it would need three ~69 mm cantilevers reaching back from the chassis
through the 1,5 mm between the collar sweep and the plunger rail — and be open at station 0,
where a pen still needs holding.

**Changing a pen** is now: push in, quarter turn, release. Out: push in a few millimetres, quarter
turn back, pull out. At any station, with no power and no tool, and the collar still never comes
off the pen, so no length is re-set. It wants a detent — the return spring's 0,41 N will not hold
a bayonet closed against a knock — and the obvious one is a shallow helix on the shoe's bearing
face, so the spring's own force drives the collar towards closed. That is not drawn yet.

### 7.12 How hard the pen can press, which is not a free choice

Asked on 2026-11-23: why does the pen need 2 N at all? It does not, and it cannot have it.

**The bot hangs on a vertical wall, so gravity presses it against nothing.** The only thing
holding it there is that the belts run from the pulleys at y = 41 out to anchors on the wall at
y = 0, so each tension has an inward component T·41/L. Carry the weight on two belts and the two
terms collapse — exactly, not approximately, and independently of where the bot is and of the
anchor distance, because the same `T/L` sum appears in both equilibria — into

```
F_wand  =  midPulleyToWall · m · g / (drop below the anchor line)
```

| drop below the anchors | 300 mm | 600 mm | 900 mm | 1500 mm |
|---|---|---|---|---|
| what holds the whole bot on the wall | 0,77 N | 0,38 N | 0,26 N | 0,15 N |

**Three pads and the pen share that one force.** Out-of-plane equilibrium is
`F_wand = F_pen + N₁ + N₂ + N₃` with every N ≥ 0, so `F_pen ≤ F_wand`, full stop. Push harder and
the three pads lift off and the bot rocks on the pen's own tip — which is not a stiff line but a
wandering one, because the two low pads at x ±32,9 are the only thing stopping the bot rolling
out of plane.

The force chain as drawn delivers **2,21 N**. That is 3 to 15 times what there is. The row
`Stiftkraft unter der Wandanpressung` is open, at −1,95 N.

**And it is why the pen has to be on a spring at all, which is the other half of the question.**
If the plunger were a rigid drive — the servo positioning the carrier, the return spring keeping
the collar against the pad, nothing compliant anywhere — then the pen force would be whatever the
standoff gave. Differentiate the line above and that is `dF/dδ = m·g / drop`:

| drop | out-of-plane stiffness | overtravel needed for 0,2 N |
|---|---|---|
| 300 mm | 0,019 N/mm | 11 mm |
| 600 mm | 0,009 N/mm | 21 mm |
| 900 mm | 0,006 N/mm | 32 mm |

**The bot is six thousandths of a newton per millimetre stiff against its own wall.** There is no
"press a little harder" regime: a rigid pen that lands short draws nothing, and one that lands
long lifts the pads at the first hundredth of a millimetre. The spring is not there to make the
force *large* — it is there to make a force *exist* across a tolerance band that paper thickness,
wall flatness and the bot's own tilt will be millimetres wide.

That band is `PLU_FLOAT`, and on 2026-11-23 it went from 2 mm to **5 forward and 2 back**. It had
been a constant that nothing in the model used, and making it real found two things in the drive
that reading it had not.

**The forward float comes from the crank, not from the slot.** Both ends of the pin's travel are
fixed by the servo, so at the drawing end the pin stands `2·crank − stroke` clear of the slot's
rear wall whatever the slot's length. The slot's job is only to hold that plus the backward
float. Written the other way round — "the lost motion must cover the float, and the crank must
turn stroke plus lost motion" — it gave crank 8,5 and a slot with 6 mm of play for 7 mm of
forward float, so the pin fouled the slot's front wall by 1 mm and the servo would have pushed
the carrier forward. Crank 8,0, slot play 8,5.

**And the slot was placed from the pin's centre instead of its face.** At full retraction that
put half the pin through the rear wall; the carrier would really have gone 1,5 mm further back
than `plu_y_free()`, and — worse — the error masked the clash at the other end. It is placed
from the face now.

**The band has to be two-sided.** A pen only ever gets shorter as it wears, which the pad follows
forward, but a collar clamped a millimetre long needs the pad to rest *behind* nominal. One-sided,
the servo is a rigid forward stop on the other side, which is the failure this whole section is
about. The carrier grew from 32 to 34 mm so the longer slot still has material behind it, and
that is free — a longer carrier is better for the couple on its rod anyway.

And the return spring's block length has to fit in front of the float, which is a specification
on a spring that has not been bought: ≤ 5,5 mm.

**What this means for §7.4.** The architecture — force from springs, never from the servo, with
the servo's lost motion keeping it out of the chain — is right and stays, and the stiffness number
above is why. What is wrong is every
number in it, and one structural thing with it: the plunger's spring has to beat a 1,57 N return
spring to deliver what should be about 0,2 N, so the pen force is the small difference of two
large sprung forces, and a 10 % error in either moves it by 70 %. Both springs have to come down
by roughly an order of magnitude, and the plunger's rate with them — 0,37 N/mm over 2 mm of float
is ±0,37 N of variation, which at a 0,2 N target is the whole force. Something like 0,05 N/mm
over 5 mm is the shape of the answer.

**And it is not a Scribbler problem, it is a polargraph problem.** Mural's bot is 0,55 kg with the
same 41 mm, so it draws with under 0,4 N too, and so does every machine of this kind. The pen is
held on the paper by the belts' out-of-plane pull and nothing else. One useful consequence:
**weight helps.** `F_wand` is proportional to mass, so the changer's extra 23 g buys 4 % more pen
force, and the `penBelowAxes = 40` the changer needs costs none of it. Another: `midPulleyToWall`
is a lever on it too — 41 → 60 mm would be +46 % — but it is a calibrated constant of the
kinematic model and Mural's, so it is not free.

The shape of the answer, not yet dimensioned: the return spring has almost nothing to do — the
pen is horizontal, so its two POM rings carry about 0,15 N of pen weight and 0,03 N of friction,
and the bayonet now defines the retracted position, so 0,2 N of return spring would do where
1,57 stands. Then the plunger's spring is about 0,45 N and the pen gets its 0,2, and all three
numbers are the same size instead of two large ones nearly cancelling. The plunger servo then
holds 6 N·mm instead of 51, which is 3 % of an MG90S — an SG90 would do, and that is worth
knowing before one is bought.

Open, and to be settled before any spring is ordered (§7.4 specifies them by rate precisely so
this can move): the target pen force and both spring rates. The float is settled at 5 mm and the
geometry has followed it. A kitchen scale against a real pen on real paper settles the rest, and
that can be done on the bench before the bot ever hangs.

### 7.13 Measuring the pen force, and why a loop round it buys less than it looks

Asked on 2026-11-24: a strain-gauge cell with an I2C converter needs no pin we do not already
have — could the servo then control the pen force in closed loop, independently of where the bot
hangs?

**Electrically it is free and the timing is right.** The bus already carries the SSD1306 at 0x3C,
the BMI270 at 0x68 and the PCA9685 at 0x40; a NAU7802 sits at 0x2A and an ADS1115 at 0x48, so
neither clashes and neither costs a GPIO. And the board is being laid out from scratch right now
(§7.9), so a footprint and a 4-pin stub cost nothing today and a respin later.

**But the loop cannot do the thing it looks like it should do.** §7.12 is statics: the pen's share
can never exceed what the belts press the whole bot on the wall with, and over a square drawing
area from 0,25·d to 0,85·d that is

| d | at the top | at the bottom | ratio | a fixed spring at half the minimum |
|---|---|---|---|---|
| 1000 mm | 0,92 N | 0,27 N | 3,4 | 0,14 N |
| 2000 mm | 0,46 N | 0,14 N | 3,4 | 0,07 N |
| 3000 mm | 0,31 N | 0,09 N | 3,4 | 0,05 N |

The ratio is always 3,4, whatever the anchor distance — it is `0,85/0,25`. A loop can hold any
setpoint below the *minimum* over the area, and so can a spring; a loop cannot raise the minimum,
and **the minimum is what decides whether the pen draws.** Worse, the thing a loop is normally for
— keeping a force constant against a varying plant — is what a soft spring already does for free.
A fixed spring gives a constant force across the whole area by construction. Scheduling more force
at the top of the area, where more is available, would make the line *less* even, not more.

So: for the force itself, closed-loop control buys **nothing**.

**What a sensor does buy**, in order of what it is worth:

* **Contact and fault detection.** Today the bot has none at all. Is the pen touching? Is there a
  pen in the station? Has a tip worn past the float? Has the bot come off its pads? Every one of
  those is a silent failure that currently shows up as a ruined drawing, and a force reading
  catches all of them.
* **Per-pen force.** Four stations, and a marker and a fineliner do not want the same force. A
  spring is one force for all four; with the servo as an actuator it becomes a setting per pen.
  This is the one that only exists *because* there is a changer.
* **It turns the estimates into numbers.** §7.4's chain has two assumed µ's in it and two spring
  rates nobody has measured. A cell is the kitchen scale, permanently attached.

**What it costs**, and this one is in §7.5 already: the plunger servo is unloaded in both end
positions today, so it can be **de-energised** once it arrives and only the 10 mm of travel draws
current. A servo holding a force cannot be switched off — it hunts, buzzes and heats for the
length of a job, and an MG90S is not a servo one wants to do that with. The way out is to trim
**at each pen-down and then let go**: what changes between pen-downs is slow (the bot has moved,
so `F_wand` has), and what changes during a stroke is the wall's own bumps at up to 100 mm/s,
which no servo loop follows anyway. **So the spring and the 5 mm of float stay either way.** The
loop would only trim the slow part.

**And a load cell is probably the wrong sensor.** The spring *is* a calibrated force transducer:
at the ≈ 0,01 N/mm the float wants, 0,02 N of force is 2 mm of carrier travel, which a linear
hall and a magnet resolve with contempt. That measures the same quantity without cutting the
force path, without a series element in the one place on the bot where depth is tightest, and
without a creep or temperature spec. It wants an analogue input, which is an ADS1115 on the same
bus and the same argument.

**Neither sees the true tip force.** Anything mounted on the plunger reads the drive force, and
between it and the paper sits the pen's own guide friction — 7,6 %, hysteretic, and the single
largest unknown in the chain. The only place that sees the tip force is the three wall pads,
where `F_pen = F_wand − ΣN`, and that is three cells and a belt-tension model to get one number.

**And "just put a footprint on it" was too glib** — raised on 2026-11-24, and it is right. The IC
is not the part: it is two supply rails to decouple, a reference, an analogue ground that wants
to be quiet, and a 24-bit sigma-delta sitting next to **two TMC2240s switching amps into motor
coils**. Either it gets its own island and its own routing discipline, which costs plane area and
layout time on a board that has not been laid out once yet, or it gets placed carelessly and is
useless on the day it is populated. An unpopulated analogue front end is not free, it is a
constraint with no payoff.

**Verdict: nothing goes on the board.** It does not need to. The SSD1306 is a plug-in module, so
its connector is already a four-wire I2C header with 3V3 and GND on it — and that is the
expansion point. Any sensor that is ever wanted is a €3 breakout on two more wires, carrying its
own decoupling, **away from the drivers**, which is where a 24-bit converter belongs anyway. That
is a better topology than the integrated one, not a compromise.

Then measure a real pen on real paper with a kitchen scale, because if a fineliner turns out to
be happy anywhere between 0,1 and 0,4 N, a fixed spring at 0,1 covers every anchor distance up to
2 m and the whole question is moot. And if a pen needs 0,3 N to lay ink reliably, the answer is
not a control loop either — it is **more mass**, because `F_wand` is proportional to it, and that
is a 200 g weight bolted to the chassis, not a sensor.

### 7.14 The enclosure

Asked for on 2026-11-24: a shell with motor standoffs and walls instead of the bare plate, a lid
with a round hole, M3 heat-set inserts (⌀4,0 × 5). Two printed parts, `PART="chassis"` and
`PART="lid"` in `shell.scad`.

**It is shaped by one measurement.** The mechanism is far narrower than the bot:

```
Mechanik   x -56,7 .. +48,2   y   0..137   z -133,2 ..  -6,5
Platine    x -66,0 .. +66,0   y  11.. 17   z -144,5 .. -32,5
Motoren    x -65,9 .. +65,9   y  27.. 72   z  -21,1 .. +21,1
```

Width and the bottom edge come from the **board**, the top from the **motors**. So the wall is
wide only where the board is — a bay at ±69,5 from y 5 to 19,5, then a 45° step in to ±61 — and
that is what lets the slack belt fall outside it. `BELT_DROP_X` moved 60 → 68 for the same
reason; the chute goes from 54° to 45°, against a 35° limit.

**The motors stay outside**, on six posts from the plate to y 50, bolted M3 × 55 from the front
into their own threads so a post is only ever in compression. Three per motor, and they are
`motor_bolts()`' own three — the outer upper one was left out of that list long ago precisely
because this post would cross the belt plane in the belt's quadrant.

**The top edge is a step**, and it costs nothing because printed front-face-down the outline *is*
the first layer: −1 over the plunger's rail for |x| ≤ 21, −24 outboard under the motors.

| | |
|---|---|
| shell | 235 cm³, **111 g**, 139 × 188 × 123 mm |
| lid | 20 cm³, **10 g**, ⌀100 hole |
| against | the old bare plate, 20 g |

**And it pays for itself in §7.12's currency.** 673 g instead of 573, centre of mass 32,8 mm
down instead of 27,7 — so **17 % more pen force everywhere**, which is the one thing that was
scarce. The 200 g of ballast §7.12 ended with is the enclosure.

**Three collisions, and no clearance row saw any of them**, because a row is a number from
constants and the wall was new. They came out of intersecting the solids:

* the **castle wall at ±24 stood 0,4 mm inside the motor bodies** (inner faces at ±23,605) → 21;
* the **board's standoffs reached r 43,5 into the magazine's front disc at r 44,2** — a 0,7 mm
  overlap that had been there since the standoffs were drawn, nothing to do with the shell →
  bolt circle 48 → 49, boss ⌀9 → ⌀8;
* the **plunger's servo crosses two walls**, the castle's side and the outboard top, and cannot
  not: the castle is only as wide as the rail plus its walls and the servo is 28 mm of body
  beyond that. Widening the box behind the motors would have needed a 10 mm step in the 8 mm
  between the motors' rear face and the servo — steeper than 45°, the one thing this part must
  not have. So it goes **through**, like the posts do, and the window is written from the
  servo's own dimensions.

Four rows now say so, and the solid intersection is part of the drill from here: `assembly.scad`
catches transforms, `CHECKS` catches dimensions, and neither catches a new body overlapping an
old one.

**The front plate is solid.** It used to be a spider in its lower lobe with a window in the
spine, because a bare plate pays for every gram — but it is the front face of a closed box now,
and a face with holes in it is not one. Three openings went:

* the lobe's spider and the spine window, +7,5 g and worth it, because the mass sits 17 mm below
  the axes and buys pen force (§7.12);
* **two ⌀24 clearance holes at the motor axes that nothing had ever come through** — the shaft
  tip is at y 30,4 and the pulley's hub ends at 27, against a plate whose back face is at 5.
  They were left from a layout where the pulley sat further forward. `Pulley hinter der
  Frontplatte` keeps that true, at 22 mm;
* the **mast's hole is blind now**, cut from the back and leaving 1 mm of plate. The mast is
  clamped at its rear end by the core bracket and only located here, so `MAST_Y0` goes from 0 to
  3 and stops being "rooted in the front shell".

The only opening left in the face that slides on the wall is the working pen's.

**Depth: 123 → 117, and here is where the rest of it is.**

| | | |
|---|---|---|
| rear disc's back face | 48,5 | |
| + return spring's working length | 60,0 | `COLLAR_Y` |
| + lift 7 + collar 7 + clearance 3 | 77,0 | `plu_y_free()` |
| + carrier 34 | 111,0 | |
| + margin | 114,0 | `PLU_RAIL_Y1` |
| + margin | 117,0 | `LID_Y` |

Six millimetres were simply slack: the rail had 7 mm of margin behind the carrier where 2 is
asked, and the lid 5. Taken.

What is left is not slack:

* **−6 mm** by moving the rear guide ring from pen-local 40 to 34, which takes the pen's guide
  base from 26 mm to the 20 that `Ringe weit genug auseinander` calls the minimum and the
  friction loss from 7,6 % to 8,7 %. Available, but it is paid for in the quantity §7.12 already
  made scarce.
* **−2,5 mm** on the spring's working length, once the spring is soft: it has to be block plus
  float plus a millimetre, which at a 3 mm block is 9 and not 11,5.
* **−12 mm** on the carrier, which is 34 because of the couple the pad puts on its rod — and
  that couple falls by ten when the pad force does. It cannot be taken on its own, because the
  slot for the servo's crank pin needs 29,5 mm of the carrier's length and the servo cannot move
  forward past the right motor's rear face. Taking it means moving the plunger servo **down**,
  out of the motors' 10 mm of overlap in z, and then forward.

So the honest figure is **117 now and about 97 after the springs**, and the order matters: a pen
on a scale, then the springs, then the plunger's layout, then the depth.

**And ending the box at the rear disc would not help.** Stopping the wall just behind the
rollers, at y ≈ 52, makes the *box* 50 mm deep and leaves the collars, the bayonet, the index
drive and the whole plunger in the open. The bot would still be 117 deep, because its depth is
the plunger's, not the enclosure's.

**The lid has a lip.** Eight M3 round a 122 × 147 plate leave spans of 56 mm, and 2,5 mm of ABS
over that span is a spring: it would stand off the wall between the screws and the box would be
shut only where it is bolted. A 2 mm ring, 3 mm deep, drops inside the wall with 0,3 of clearance
and takes that over — the joint is closed everywhere and the screws only hold it on. It is
interrupted at the eight bosses, because they are already there.

**And the bayonet has its detent** (§7.11), as a nib on each shoe's bearing face: 0,4 mm proud,
1,5 wide, at the inner end where the collar's rim arrives last. Lifting over it costs 0,4 mm of
return spring — 0,07 N — which on a 30° ramp at r 10,5 is about 2,5 N·mm of resisting torque.
That is weak, and the number is a calculation, not a measurement: the honest place to settle it
is a printed collar and a printed drum, which §7.8 already asks for as a pair.

Left: cut-outs for the card slot and the display once the board is laid out.

### 7.15 The belt bracket, and the window that is four millimetres wide

The last mechanical part: one per side, carrying the idler of §7.10 and the chute that leads the
slack run out past the magazine. `belt.scad`, `PART="bracket"`, 7,4 cm³, **3,5 g**.

**It is its own part and not a feature of the shell**, because the chute is a thin slab lying in
the belt plane at y 38…45 with nothing under it: in the shell, printed front face down, it would
be an 18 mm bridge out over the pulley, and the gusset that would fix that lands in the pulley's
hub. Lying on its own ramp, every surface supports itself.

**It takes no motor load.** The motor stands on the shell's six posts; this sees the idler's
0,11 mm of preload and the weight of a hanging belt.

Three things shaped it, all found by intersecting solids:

* **The idler's pin is a cantilever.** The idler sits at x 33,9 and the pulley's hub is
  x 34,75…54,75 over y 27…49, so nothing may reach the pin's station from outboard at the belt
  plane. The boss stands in front of the pulley, which starts at y 27, and a ⌀3 pin reaches back.
* **Everything outboard runs in the band y 35…45**, the only depth where the pulley is just its
  ⌀9,68 of teeth. In front of it and behind it the ⌀20 hub and its flange block the corridor,
  and a web from the upper foot straight to the chute's outer end cuts through the hub at x 52.
* **The pulley's envelope is subtracted from the part.** The chute's line is tangent to the teeth
  at the pulley's bottom — that is where the belt leaves — so the channel's inboard lip would sit
  inside them. The cut is not a repair, it is what shapes the chute's mouth.

**Resolved on 2026-11-24: the chute goes under the post and through the wall.** The window it
had to thread was four millimetres wide — between the outer motor bolt's post, whose bottom is at
z −20, and the shell's top-outboard edge at −24 — for five and a half of channel. Over the post
would have needed 21°, and 35 is where a belt stops sliding, so under was the only side. At 57°
it clears the post by 1,4 mm.

What 57° then does is cross the shell's side wall instead of clearing it, and **no angle does
both**: steeper puts the chute lower at x 61 and deeper into the wall, flatter puts it into the
post. Lowering the shoulder to clear it was costed and dropped — at −39 it would have let the
board's top strip out of the box and moved two lid bolts into mid-air, three cascading changes
for one millimetre of margin.

So the wall gets a window, which is what it already has for the plunger's servo and six holes
for the motor posts. It is 8 × 21 mm, written from the chute's own line, and the belt moves
through it — which is what a belt slot in a machine frame is. `BELT_CHUTE_Z` goes −30 → −48 and
`BELT_DROP_X` 72 → 71 with it.

**It also found a bug in the shell.** The 45° step from the front bay to the rear section was a
`hull()` between the two outlines — and `hull()` convexifies, so the castle's notch was filled
in across the whole step. 560 mm³ of wall exactly where this bracket's webs run, and no clearance
row could have seen it. It is a stack of 0,4 mm slices now, which is what a slicer would have
made of a 45° face anyway.

### 7.16 What holds the mast, and how the index servo's lead gets out

Two questions from the assembly view on 2026-11-24, both right, and a third behind them.

**The socket is 2,5 mm deep.** `MAST_SEAT_WALL` 1 mm of plate, then y 3,0…5,5 of ⌀6,1 bore on a
⌀6 tube. That is not an oversight: it is the entire depth budget. The drum's front disc starts at
y 6 and its hub is ⌀20, so **inside r 44 the plate's back face has 0,5 mm of headroom** and
nothing may stand off it. Everything the foot does has to happen inside the plate's own 3 mm.

Which is why the obvious answer does not fit. A radial grub screw wants ⌀3 plus wall in a plate
that is 3 thick; and even if it fitted, the key would have to reach it along 40 mm of hole to the
plate's outer edge, because there is no access anywhere inside r 44 — the drum covers all of it.
A bayonet wants 2,2 mm for the pin's axial leg before any travel. A circlip wants the 0,5 mm of
headroom that is not there.

**The third problem is the one that sizes the fix: a round shaft in a round bore transmits no
torque.** The core bracket carries the index servo and is held by the mast *alone*. Nothing else
reaches it — the pen shafts sweep r 31…42 at every angle over their whole length (to y 137 with
the long pens), and the drum's discs are hub-plus-arms, so no fixed part can come forward through
them either. §7.4's own conclusion, "the index drive lives inside the core the ring encloses", is
also a statement that the core has exactly one connection to ground.

So the servo's reaction is a free couple about the mast axis with only friction under it:

| | |
|---|---|
| hanging on the socket | bracket 0,9 g + crank 0,8 g + FS90R 9 g + a gram of pins = **11,7 g** |
| its bending moment at the foot | 0,115 N × 66 mm = 7,6 N·mm |
| pressed into a 2,5 mm socket wall | 3,0 N |
| friction torque, µ 0,40, r 3 | **3,64 N·mm** |
| needed to index (§7.4) | 2,1 N·mm |
| at the servo's stall | 147 N·mm |

A factor of 1,7 in normal operation and nothing at all if a pen ever catches: the core would
swing round the mast until the lead stopped it.

**The notch.** The lead channel crosses the socket as a slot `MAST_LEAD_W` = 4,2 wide, and
**only on the side the lead leaves on** — 273° of bore is left, and a C of more than 180° holds a
cylinder. The tube's end is sawn open on that side, two cuts `MAST_NOTCH_W` = 4,0 apart and as
deep as the seat, down to the axis. The lead turns out of the bore through the opening; the two
horns that are left bear on the channel's walls. One feature, three jobs:

| | |
|---|---|
| torque at stall | 35 N per horn on 5,6 mm², **6,3 MPa** — ABS takes it |
| torque while indexing | 0,09 MPa |
| backlash from 0,2 mm of fit | 2,56°, which is 0,70 mm at the crank against ½ `GEN_PIN_D` |
| axial | nothing — see below |

**Axial is a separate job and the plate cannot do it either.** The mast is bonded in with
retaining compound: 47 mm² of ⌀6 × 2,5 joint, 1,1 kN at 25 MPa. That is honest rather than lazy
— nothing ever services this part. The drum slides off over it, the bracket unclamps, and the
lead pulls out through the bore. Nothing in operation pulls on it anyway; what the bonding is
for is assembly and handling, which is exactly where a 12 g group on a 2,5 mm spigot walks out.

**And it settles the open question in §7.8: the mast must be hollow.** The lead has no other way
out of the core — the annulus is swept for the pens' whole length and the discs are arms — so it
is a ⌀6 × 1 precision tube, not ground rod with the lead outside. ⌀6 × 1 is as much a stock size
as 6 × 1,5 and costs 14 % of the bending stiffness on a beam that carries 12 g.

**The channel runs at 90°**, straight out to the +x side at the magazine's own height, 4,2 × 2,0
in the plate's back face, from the axis to r 45,2 — past the drum's rim at 44,2 and inside the
board's hole at 46,5, so the lead can leave the 1 mm gap behind the plate and turn to the board.
The obstacles on that face inside the lobe are the pen hole and the plunger's feet (0°), the
roller posts (45, 165, 285), the two low pads (135, 225) and the board's five standoffs (60, 120,
180, 240, 300). The widest free sector of that list is 60…120 and its middle is 90. The board's
own connector has to come to the end of it, which is a constraint on a layout that does not exist
yet — so it is written in the model, where the layout will read it.

Its floor is the socket's floor, so the lead turns out of the bore without a step, and its roof
is the drum's front disc 0,5 mm behind: a covered trough rather than a hole. The three wires lie
flat side by side in it, which is the only way 2 mm of depth takes them, and both channel rows in
`CHECKS` are written against that and not against a round bundle.

**What this cost in the model:** ten new rows (131 now, one still open), `MAST_ID` 3 → 4,
`mast_lead()` drawn as a body so an assembly view shows whether there is a way out at all — there
was not — and three dimensions that were living in two files each moved into the config:
`POST_D`/`BOSS_D` out of `shell.scad` and `CLAMP_OD`/`CLAMP_L` out of `core.scad`. The last pair
is why `Mast steht hinter der Klemme vor` exists: the lead has to leave the bore through the
3,5 mm of tube standing out behind the clamp, and nothing had ever looked at the other end of it.

**One lesson about the drill, not the part.** The boolean intersection of `mast_lead()` against
chassis, drum, bracket, rail and board came back empty on the first run — because the test file
was in the scratchpad and its `include <scribbler_config.scad>` silently failed, so every body
was empty. A positive control (the lead alone, 735 mm³) is part of the drill from here; an empty
intersection only means something if a known-non-empty one is non-empty in the same run.
