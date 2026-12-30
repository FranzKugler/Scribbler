# Scribbler — plan

A wall-hanging two-belt pen plotter (polargraph), built on the mechanics and kinematic model of
[nikivanov/mural](https://github.com/nikivanov/mural) and on the house firmware scaffolding of
DoorOpener / QlockThreeW32: own setup portal, Svelte 5 UI in the house look, expert lock, debug
tab with log ring, storage explorer, OTA over a GitHub release channel, first-flash page.

Status 2026-12-30: phases 1–7 of the firmware are built, the board was ordered on 2026-12-26, the
mechanic is version 1.0 in [hardware/mechanic](hardware/mechanic). Nothing has drawn a line on a wall
yet. Written 2026-11-12; sections 0 to 2 and 6 are the plan and its reasons as of then, with later
decisions noted where they were made.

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

**Load switch between VBUS and VS** (since the 85 x 60 board, 2026-11-19): the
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
| In2.Cu | power: VS (20 V) everywhere, islands +5V, +5VD, +3.3V, VBUS | copper 0.5 oz | 0.0152 mm | |
| prepreg | | 7628 | 0.2104 mm | 4.4 |
| B.Cu | signals | copper 1 oz | 0.035 mm | |

B.Cu references In2, which is split into islands: a B.Cu trace crossing an island boundary loses
its return path. USB runs on F.Cu over the solid GND throughout; B.Cu takes short and slow nets,
or runs along island boundaries.

One board since 2026-12-26: `hardware/pcb` is 85 x 60 mm, routed anew from the outline and placement
of the former `pcb-85x60` - M2 corner holes with room for a standoff, 10 x 10 mm kept free around
each TMC for a heatsink, SD beside USB-C at the bottom edge, buck bottom right. It has a **VBUS**
island on In2 for the load switch besides the four nets below. The earlier boards, 80 x 80 mm among
them, are in `archive/hardware/`.

The islands as they were routed on the 80 x 80 board (2026-11-18), each fed through vias, priority
above the VS fill. The reasons still hold, the coordinates are that board's:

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
   *2026-12-30:* the pen turret, which has gone by "phase 8" as well, has its mechanic; the firmware
   for it is open (§7).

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

## 7. Pen turret (phase 8)

Six pens in a turret instead of Mural's single fixed holder, so a job can draw in colour.

The mechanic is done as version 1.0 (2026-12-30) and lives in
[hardware/mechanic](hardware/mechanic). [description.md](hardware/mechanic/description.md) there is
the source for dimensions, parts, assembly and everything not yet verified; it is not repeated here.
It replaces the four-pen changer that filled this section until then. That design is in the git
history up to commit 62f165a and in `archive/hardware/`; none of its numbers apply any more.

### 7.1 What was decided

| | Four-pen changer (dropped) | Turret, version 1.0 |
|---|---|---|
| Pens | 4, bare shafts of 9.5–10 mm | 6, 8–12 mm barrel in a TPU insert |
| Active pen | 40 mm below the pulley axes | on the line between the pulley axes, as in Mural |
| `penBelowAxes` | 40 mm | 0 |
| Index drive | Geneva inside the pen circle, FS90R | Geneva wheel on the rear of the drum, MG90S 360 degrees |
| Pen lift | plunger with springs | lever with a flexing blade, a return spring per pen |
| Pen stroke | 7 mm | 8 mm |
| Mass | 0.57 kg | about 1.1 kg (calculated) |
| Board | 132 x 108 with a hole, never laid out | `hardware/pcb`, 85 x 60 |

### 7.2 What it does to the model

The values for `Kinematics::Geometry` are in description.md, "Numbers the firmware needs". They are
calculated; weigh the bot before calibrating. The drum is one pen lighter or heavier with every pen
that is missing or added, so calibrate with the set of pens that will draw.

On a vertical wall only the belts press the bot against it, with about `midPulleyToWall · m · g /
drop`: roughly 0.4 N at one metre below the hooks, less further down. The pen takes its share of
that, so a pen that presses harder pushes the bot off its glides. The force of the lever's blade at
the pen has not been measured. A kitchen scale settles it.

### 7.3 Left to do on the mechanic

See "Not verified yet" in description.md. First of all: hang the bot up with the cover on and see
whether the lower glides press against the wall.

### 7.4 Left to do in the firmware

- **Geometry:** the bot's own values in `Plotter::geometry()`. The defaults stay Mural's for the
  reference table.
- **Turret:** a module that owns the index servo (SERVO1/J4) and the hall reading: homing after
  power-up, indexing by one pen, an error when no edge comes. Sequence, stop time and threshold are
  in description.md, "Hall sensor, indexing and homing". Only with the pen up.
- **Pen lift:** the angles for raised and drawing, and the service position as a command of its own.
- **Job format:** a line that selects a pen - a new line type, so older parsers skip it (CLAUDE.md,
  "Job format"). The converter in the Jobs tab then has to emit it per colour.
- **API and web UI:** select a pen, and home the turret.
- **Display:** the cover is made for a 1.5" SH1107 with 128 x 128, `Display` still drives the
  0.91" SSD1306 with 128 x 32 of §0.5.

### 7.5 Electronics

The board has all of it. The PCA9685 (U8) drives J4–J7: SERVO1/J4 is the turret, SERVO2/J5 the pen
lift, two are spare. J8 is the analogue input for the hall sensor on GPIO10 = ADC1_CH9, filtered by
R24/C32; R25 is a pull-up that stays unfitted. One sensor is enough: six magnets, one per pen, the
one of pen 1 reversed.

The firmware follows since 2026-12-26: `Servos` drives U8, the pen lift sits on SERVO2, and `Hall`
reads J8 into the Hardware tab. Nothing interprets that reading yet.

Switch the turret servo's signal off after every step. A 360 degree servo creeps on a pulse that is
not exactly its centre, and the Geneva drive holds the drum without it.
