# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Status

**Phases 1–7 built (PLAN.md section 3), v0.1.0 released.** What exists: the house scaffolding copied from
DoorOpener and renamed (portal, SPA, OTA, expert lock, log ring, storage explorer, mock server,
release workflow, first-flash page), `src/Board.h` from the schematic's netlist,
`src/Kinematics.*` with host tests, the hardware modules with a bring-up tab, and the
calibration flow (state machine, Setup tab), and jobs from the SD card in Mural's format (Plot
tab), drawn through a look-ahead planner sliced onto both belts by a task of its own, and an SVG
converter in the Jobs tab that writes those jobs. None of it has run on hardware.

**Phase 8, the four-pen changer, is drawn** (PLAN.md section 7). What exists of it: the collision
model in [hardware/scad](hardware/scad) with thirteen printable parts — chassis and lid,
magazine and its fit gauge, Geneva wheel and crank, core bracket, collar, roller bracket,
plunger rail and carrier, belt bracket and the POM guide ring — all exporting,
and an assembly view of the same parts in colour (`assembly.scad`); 131 clearance checks, 130 of
them passing and one marked open — the plunger presses the pen harder than the belts press the
whole bot against the wall, PLAN.md §7.12; and `Kinematics::Geometry::penBelowAxes`, which the
changer needs and which nothing sets yet.
**Nothing has been printed or built**, no spring has been ordered, and no firmware knows about
any of it.

[PLAN.md](PLAN.md) is the source of truth for everything not
built; this file describes what is, plus the rules. Do not describe here what has not been built.

## Project overview

Scribbler is firmware and web UI for a wall-hanging belt pen plotter (polargraph). The bot hangs
from **one** GT2 belt: both its ends are anchored at the wall, it comes down to the bot, round one
pulley, hangs in a slack U underneath, and goes back up round the other. Two NEMA17 steppers wind
it, a servo lifts the pen. The run after each pulley is therefore the slack side, which is why
each pulley needs an idler to hold the belt in mesh — PLAN.md §7.10.

It is a fusion of two things:

- **Mechanics, kinematic model and job format** after [nikivanov/mural](https://github.com/nikivanov/mural)
  (CC BY-NC 4.0 — attribution required, non-commercial). Mural is re-implemented, not vendored.
- **House scaffolding** from DoorOpener / QlockThreeW32 — use the `xiao-esp32s3-project` skill and
  copy the modules from `w:/home/franz/Workspace/DoorOpener` as it describes: own setup portal,
  Svelte 5 UI, expert lock, log ring + debug tab, storage explorer (LittleFS/NVS, here also SD),
  OTA via GitHub release channel (stable/edge), first-flash page, `server.js` mock.
- **Stepper stack**: FastAccelStepper for the step pulses, as in `../Rotator`; the drivers are
  TMC2240 over SPI (Rotator has TMC2209 over UART, so only the step side carries over).

Planned layout:

```
src/        firmware (PlatformIO, Arduino core 3.3.x via the pioarduino fork)
test/       host unit tests for Kinematics (pio test -e native)
web/        Svelte 5 + Vite: SPA (index.html) and setup portal (portal.html), one build
web/src/worker/   SVG → job pipeline, runs in a web worker
data/       build output of web/, flashed as LittleFS (gitignored)
docs/       first-flash page (GitHub Pages)
scripts/    version stamping, manifests, icons
server.js   mock of the device's REST API
hardware/pcb/     KiCad project for the own board, 80 x 80 mm (Scribbler.kicad_pro)
hardware/pcb-85x60/   the same circuit on an 85 x 60 mm board, its own KiCad project
hardware/scad/    OpenSCAD: the pen changer's collision model and printed parts
hardware/stl/     bought parts: the vendor STEP and the mesh made from it
hardware/mural/   Mural's own CAD, local reference only (gitignored, CC BY-NC)
```

Two boards, one circuit: each folder holds a full KiCad project with its own copy of the
schematic. A schematic change goes into both - copy `Scribbler.kicad_sch` across, then F8
(Update PCB from Schematic) in each. Both use the symbol libraries in `hardware/pcb/` (absolute
paths in the lib tables); the 85 x 60 project carries its own `libs/` only for the 3D models
(`${KIPRJMOD}`). Same pins, same firmware.

**KiCad files are never edited as text** (`*.kicad_sch`, `*.kicad_pcb`, `*.kicad_pro`, libraries,
lib tables) — every change goes through the Konnect MCP tools, see the `konnect` skill. The
board's design rules live in [hardware/pcb/.konnect/project.json](hardware/pcb/.konnect/project.json)
(added with `add_design_rule`, read with `list_design_rules`) and restate PLAN.md §0.2–0.4; change
both together.

## Hardware target

The own board in [hardware/pcb](hardware/pcb) — `Scribbler.kicad_sch` is the finished
schematic: **XIAO ESP32-S3 Plus** (16 MB, house standard
unchanged), **2 × TMC2240 in SPI mode** on a shared bus with one CS each, BMI270 IMU, SSD1306
display and PCA9685 servo driver on I2C, microSD in SD_MMC 1-bit mode, servo on 5 V, USB-C PD input (CH224A). The pin map
is [src/Board.h](src/Board.h), taken from the schematic's netlist — the XIAO Plus's back-pad
mapping (D11–D19) is inconsistent across Seeed's wiki pages, so the schematic symbol is the
authority. When the schematic changes, export the netlist (`kicad-cli sch export netlist`) and
compare it with `Board.h`; nothing does that automatically. Keep STEP/DIR/ENN off strapping pins
(GPIO0, 3, 45, 46). GPIO43/44 stay free for a UART console.

The PCB has four layers, JLCPCB's JLC04161H-7628 (1.6 mm): signals on F.Cu/B.Cu, solid GND on
In1, power islands (VS, +5V, +5VD, +3.3V; on the 85 x 60 board also VBUS before the load
switch Q1) on In2; net classes Default, USB (diff pair), Motor,
Power_VS, Power_5V, Power_3V3, GND - values and reasons in PLAN.md §0.6.
Class values and patterns go through Konnect (≥ 0.13: `create_netclass`, `assign_net_to_class`,
with KiCad closed - they write the `.kicad_pro`); diff-pair width/gap and the stackup's
thicknesses have no tool and are set in Board Setup. Konnect 0.2.x wrote net classes into the
`.kicad_pcb` and could not read KiCad 10 boards - check `get_installation_info` when a Konnect
result looks wrong. [scripts/pcb_setup.py](scripts/pcb_setup.py) sets the layer count through
KiCad's IPC API (KiCad writes the file, so the never-as-text rule holds).

No shaft encoders: the finished schematic dropped the optional J7/J8 and grounds the TMC2240's
ENCA/B/N inputs — PLAN.md §0.3. The
BMI270 measures the bot's tilt γ (validation and calibration of the kinematics, sway, "off the
wall"). Driver registers are touched only by `Driver.*` (planned).

A breadboard rig with TMC2240 breakouts wired to the same pins needs no second map.

The OLED is always optional at runtime: missing display = no-op, never a boot failure. In portal
mode it shows the AP name and `192.168.4.1`.

If Mural's own board is used instead (Bart Dring's "TMC2209 Pen/Laser"): it has a **classic
ESP32 (WROOM)**, not an S3 — confirm with `esptool chip-id` / `flash-id`. The deviations from the
house standard (partition table, no `usb-reset`, no `BOARD_HAS_PSRAM`, bootloader offset `0x1000`
on the first-flash page) are in PLAN.md §0.1; each must carry its reason as a comment where it is
set. Its pin map as Mural uses it — **verify against `firmware/tmc2209_Pen_Laser.h` in
bdring/TMC2209_Pen_Laser** before trusting it:

| Function | GPIO |
|---|---|
| Left STEP / DIR / DIAG | 14 / 12 / 36 |
| Right STEP / DIR / DIAG | 25 / 26 / 39 |
| Motor enable (LOW = on) | 13 |
| TMC UART RX / TX (shared, addr 0 = left, 1 = right) | 16 / 17 |
| Pen servo | 21 |
| SD (SPI) SCK / MISO / MOSI / CS | 18 / 19 / 23 / 5 |

All pins live in `src/Board.h` and nowhere else.

## Firmware modules (the plotter's part)

The house modules (`Portal`, `WebRoutes`, `OtaUpdate`, `Expert`, `LogBuffer`, `FileRoutes`,
`NvsRoutes`, `Settings`) are DoorOpener's; their headers say what they are. The plotter's:

| File | Owns | Is not |
|---|---|---|
| [src/Board.h](src/Board.h) | every pin, from the netlist | configurable at runtime |
| [src/Kinematics.cpp](src/Kinematics.cpp) | Mural's belt model, pure C++ | aware of steps or Arduino |
| [src/Driver.cpp](src/Driver.cpp) | `Driver::` — both TMC2240 over SPI: current, microsteps, ENN, status | the step generator |
| [src/Motion.cpp](src/Motion.cpp) | `Motion::` — FastAccelStepper on STEP/DIR, steps ↔ belt mm (rounded), jog, stop | Cartesian, or a task of its own (both come with the planner) |
| [src/Servos.cpp](src/Servos.cpp) | `Servos::` — the PCA9685 behind J4–J7: pulse widths in µs, sent only on change | aware of angles or of which servo does what (`Board.h`) |
| [src/Pen.cpp](src/Pen.cpp) | `Pen::` — the pen lift on SERVO2/J5, ramped in `poll()`, `settled()` | blocking (Mural's is) |
| [src/Hall.cpp](src/Hall.cpp) | `Hall::` — the linear hall sensor on J8 (GPIO10), in mV | aware of stations, or of whether a sensor is plugged in |
| [src/Display.cpp](src/Display.cpp) | `Display::` — SSD1306, four lines, redrawn on change | required: absent = no-op |
| [src/Imu.cpp](src/Imu.cpp) | `Imu::` — BMI270, tilt by complementary filter | an input to the motion |
| [src/HardwareRoutes.cpp](src/HardwareRoutes.cpp) | `Hw::` — `/hardware*`, all behind the lock | state-aware; a raw jog or motors-off makes Plotter forget its position |
| [src/Plotter.cpp](src/Plotter.cpp) | `Plotter::` — the state machine, what each state allows, the calibration flow, the Kinematics model | the job runner or the planner |
| [src/PlotRoutes.cpp](src/PlotRoutes.cpp) | `Plot::` — `/calib/*`, `/jog`, `/home`, `/stop`, `/pen`, `/plot/*`; open | a second state table — every handler asks Plotter |
| [src/Planner.cpp](src/Planner.cpp) | `Planner::Queue` — junction speeds, look-ahead, trapezoids, time slices; pure C++ with host tests | aware of belts, pen or time |
| [src/Path.cpp](src/Path.cpp) | `Path::` — the planner plus a task on core 1 (prio 5) that slices it every 2 ms, solves each slice and feeds both belts with `moveTimed()` in lockstep; only FastAccelStepper caller while active | aware of jobs or the pen |
| [src/JobFormat.cpp](src/JobFormat.cpp) | one job line, parsed; pure C++ with host tests | aware of files |
| [src/JobRunner.cpp](src/JobRunner.cpp) | `JobRunner::` — a job on the card: the sliced dry-run check, commands one by one, progress by distance | the executor (that is Plotter, and later the planner) |
| [src/Checkpoint.cpp](src/Checkpoint.cpp) | `Checkpoint::` — one NVS record (namespace `checkpoint`): job name and size, file offset and line, mm done; taken by Plotter at pen lifts (path dry), at most every 10 s, and when a run starts | the position — after a restart the bot is homed again |
| [src/SdStore.cpp](src/SdStore.cpp) | `SdStore::` — the card, SD_MMC 1-bit, mounted at boot in app mode | required: no card = no plotting, not no boot |
| [src/JobRoutes.cpp](src/JobRoutes.cpp) | `Jobs::` — `/jobs*`: list, streamed upload (.part + rename), download, delete; open | a file manager outside `/jobs` |

`main.cpp` starts the drivers right after the settings (motors off), then one `Wire` bus for
servo driver, display and IMU, in that order - the pen goes up first. The display names the access point in portal mode and the address otherwise.

Every FastAccelStepper call comes from `loop()` for now - one caller, the case the library is
built for. When the planner arrives, its motion task becomes the only caller instead.

Things marked in the code as **unverified until a board exists**: the TMC2240 register values
(check `IOIN.VERSION` = 0x40 first), the IMU's axis mapping and signs (constants at the top of
`Imu.cpp`), which DIR level lengthens which belt (top of `Motion.cpp`; jog +10 mm and watch),
the servo pulse range.

### The plotter's states (Plotter.h)

`unconfigured` (no anchor distance) → `needsRetract` (wind both belts to the stop by jogging) →
`retracted` (lengths known: 40 mm each; pulley calibration happens here) → `extendingHome` →
`atHome` (hang the loops on the pins) → `ready` (Cartesian moves) ⇄ `plotting` ⇄ `paused`.
Changing the anchor distance, jogging a belt, a raw jog or motors-off from the Hardware tab, an
emergency `/stop` during a move, and a restart all go back to `needsRetract`; the position is
not persisted - the job is: a checkpoint survives all of these, and once homed again
`/plot/continue` goes on from the last pen lift. Finishing or cancelling a job drops it. Pausing or cancelling a job brakes at once and keeps the position. Moves outside a job (homing, jogs) are point-to-point in belt space
(`Motion::moveBelts`: both belts on scaled copies of one ramp). A job goes through `Path`:
pen-down moves at `drawSpeed`, pen-up at travel speed, both straight; a pen change first lets
the path run dry; pause and cancel brake on the path within v²/2a (`Planner::Queue::stopSoon`),
and a resume pushes what the stop cut off before reading on. A finished
job returns home. `plotter.underruns` counts slices that found a step queue empty — should be 0.

### REST: plotter (open; firmware, `server.js` and `api.js` share it)

- `GET /currentState` carries `plotter`: `state`, `moving`, `anchorDistance`, `pulleyDiameter`,
  `pulleyRun`, `microsteps`, `penDown`; once configured `width`, `maxY`, `home{x,y}`; from
  `retracted` on `belts{left,right}` in mm; when `ready` `position{x,y,target}` and `tiltModel`;
  `tiltImu` whenever the IMU reads (degrees).
- `POST /calib/anchor {mm}` (300–5000), `/calib/retracted`, `/calib/home`, `/calib/hung`,
  `/calib/pulley/extend {mm}` (100–2000, left belt), `/calib/pulley {measured}` (within ±20 %),
  `/calib/pen {up, down}`.
- `POST /jog` — `{side, mm}` before homing, `{dx, dy}` when ready. `POST /home`, `POST /stop`
  (never refused), `POST /pen {state|angle}`.
- `POST /plot/start {name}`, `/plot/pause`, `/plot/resume`, `/plot/stop`,
  `/plot/config {drawSpeed}` (1–100 mm/s), `/plot/continue` (the checkpointed job, when ready),
  `/plot/forget` (drop the checkpoint). `/currentState` then carries `plotter.job`
  (`name`, `phase` idle|checking|running|finished|failed, `total`, `done` in mm, and `error`
  plus `line` when it failed) and `drawSpeed`; `plotter.checkpoint` (`name`, `done`, `total`)
  while one is stored; `position` also while plotting or paused.
- `GET /jobs` → `{card: {present, total, used}, jobs: [{name, size}], truncated?}`;
  `POST /jobs/upload?name=` (multipart, streamed); `GET /jobs/read?name=[&download=1]`;
  `POST /jobs/delete {name}`. Names: `[A-Za-z0-9._-]{1,64}`, no leading dot.
- Refusals: `notConfigured`, `wrongState`, `busy`, `outsideArea`, `unreachable`, `noPulleyRun`,
  `motion`, `noCard`, `noCheckpoint`, `jobChanged` (409); `badValue` with `errorDetail`, `jobName` (400); `jobNotFound` (404);
  a job's own failures (`jobEmpty`, `outsideArea` with `line`, `jobRead`) land in `plotter.job`.

### REST: hardware (firmware, `server.js` and `api.js` share it)

- `GET /hardware` — `motorsEnabled`, `motorCurrent`, `maxCurrent`, `microsteps`, `pulleyDiameter`,
  `motion` (`ready`, `moving`, `stepsPerMm`, `belts[]` with `side`, `steps`, `mm` counted from
  boot, `moving`), `drivers[]`
  (per side: `present`, `version`, and when present `temperature`, `supply`, `stallGuard`,
  `currentScale`, `standstill`, fault flags, `globalStatus`, raw `drvStatus`), `pen`
  (`present` - the servo driver, not the servo -, `angle`, `target`, `down`, `settled`, `upAngle`,
  `downAngle`), `hall` (`millivolts`, `offset` from the 1650 mV at rest), `imu` (`present`, and when
  present `tilt`, `tiltAccel`, `rate` in degrees, raw `accel[]`/`gyro[]`, `samples`),
  `display.present`. NaN goes out as `null`.
- `POST /hardware/motors` — `{enabled}`; switching off while a belt moves is `409 busy`.
- `POST /hardware/jog` — `{side: "left"|"right", mm}`, ±1000 mm; `409 motorsOff` / `409 busy`.
- `POST /hardware/stop` — both belts, ramped.
- `POST /hardware/pen` — `{state: "up"|"down"}` or `{angle}`.
- `POST /hardware/config` — `{motorCurrent, microsteps, pulleyDiameter, penUp, penDown}`, each
  optional; validated whole before anything is applied; a scale change (microsteps, pulley)
  rescales the step positions and needs standstill (`409 busy`); stored through
  `scheduleSettingsSave()`.

All behind the expert lock; refusals are `badValue` with the field in `errorDetail`. The mock's
right driver is absent on purpose, to show that card.

## Coordinates and kinematics

- Frame: origin at the **left anchor**, +x towards the right anchor, **+y down**. `d` = anchor distance.
- Image (job) coordinates: origin at the top-left of the drawing area, which starts 0.2·d right of
  the left anchor and 0.25·d below the anchor line; width 0.6·d. Units: mm.
- `Kinematics` maps image (x, y) → belt lengths using Mural's rigid-body model: the bot tilts by γ;
  γ comes from a torque equilibrium of the belt forces and the bot's weight, iterated and
  warm-started from the previous point; each leg gets the out-of-plane offset to the wall and a
  belt-elongation correction `L / (1 + k·F)`. Details and constants: PLAN.md §1 and Mural's
  `KinematicModel.md`.
- `Kinematics` is pure C++ with no Arduino includes, so it builds and is tested on the host. Its
  tests compare against [test/test_kinematics/reference.h](test/test_kinematics/reference.h),
  generated by [scripts/kinematics_reference.py](scripts/kinematics_reference.py) — a line-by-line
  Python port of Mural's own code, deliberately not of ours. Regenerate only on purpose; CI runs
  the script with `--check`.
- `Geometry::penBelowAxes` is the one thing in the model that is **not** Mural's: it lets the pen
  sit below the line of the pulley axes, which Mural's bot never does. It enters in one place,
  `_dp = q + penBelowAxes`; `_dm` runs from the tangent line, which is also what `torque()`
  balances about, so neither knows where the pen is. The default is 0 and the reference table is
  generated at 0, so the transcription stays checkable. Why the changer needs it: PLAN.md §7.1.
- Two solvers for the one model: `solve()` (ours: brackets and refines the root of the full
  torque balance — the answer belongs to the point, not to the route) and `solveMural()`
  (Mural's grid search, kept only so the transcription stays checkable against the reference).
  The firmware uses `solve()`. Mural's does not converge after a jump and chatters by a grid
  step at standstill; the tests show both and hold `solve()` to within half a grid step of
  Mural's wherever Mural's converges. The reference is a *path*, not a set, because Mural's
  solver is warm-started.
- The planner works in Cartesian mm; belts appear only at the last step (slice → `Kinematics` →
  step targets). Do not let belt lengths leak into the planner.

## Motion

- Step pulses come from FastAccelStepper. While a job runs, `Path`'s task (core 1, priority 5) is
  its only caller: slices of 5 ms, kept 50 ms ahead, each a `moveTimed()` of the same duration on
  both belts, with the rounding drift carried per belt. Outside a job, `loop()` calls it
  (`Motion::jog`, `moveBelts`). Never both: `Path::start()` refuses while a belt moves.
- Pen limits are the planner's (300 mm/s², junction deviation 0.05 mm); belt speeds follow from
  where the bot hangs - near the edges a belt can be faster than the pen, by 10 % at most (at
  d = 1 m; 5 % at 2-3 m - Mural's model, measured by finite differences over the area,
  2026-11-16). Too little for a belt-speed limit of its own; the pen limits cover it.
- Pen moves are segments in the same queue, so ordering between pen and motion is never a race.
- The device states and the actions each state allows are in one table (`PlotterState`); every
  refusal is a code (`notHomed`, `busy`, `noCard`, …), never a sentence.

## Pen changer geometry (hardware/scad)

Being designed, PLAN.md §7. [hardware/scad/README.md](hardware/scad/README.md) is the working
document; this is what must not be broken from elsewhere.

- **One frame, one set of constants.** Origin is the midpoint of the pulley axes projected onto
  the wall: +x right, +y away from the wall, +z up. Every number lives in
  `scribbler_config.scad` with its source tagged `[K]` firmware, `[S]` measured, `[D]` decided —
  and so do the checks. A dimension used in two files is a bug.
- **Angles** are measured from +z towards +x, the way `station_xz()` does it.
- **A part drawn as a 2D profile in the bot's x/z plane is in a left-handed frame** — (bot x,
  bot z, bot y) swaps two axes, so no rotation places it and `rotate([-90,0,0])` turns it upside
  down without saying so. Each such part carries one `mirror([0,1,0])` inside it, so the exported
  STL stays the real part, and uses `station_part_angle()` for anything angular. No clearance
  check can catch this class; `assembly.scad` is what catches it.
- **The machine never touches a pen.** It touches an adapter set that varies with the pen and
  never with the machine: the ⌀24 collar at the back, and two ⌀12 POM guide rings that are what
  actually slides in the sleeve. Pens are 9,5…10 mm; the bore is 12,1 and is sized for the rings.
  A part that is both on the pen and in the bore has almost no wall — check it before drawing it.
- **The pen shafts sweep a ring**, r = 31…42 round the magazine axis — with their guide rings
  30,5…42,5 — at every angle and over the
  pens' whole length. Nothing fixed may be in it. The index drive therefore lives inside the core
  the ring encloses. Anything that has to *touch* a pen does so through its collar, which is ⌀24
  on a ⌀10 shaft: the band **r 43…48,5 is collar that is never shaft, at any depth**, and that
  5,5 mm is the only place a fixed part may make contact. It is where the plunger's pad pushes.
- **A sliding pair that the index drive has to turn under load does not work.** Printed ABS on
  ABS is µ = 0,35…0,45, and four collars dragging on a fixed ring cost 223…287 N·mm at the crank
  against the FS90R's 147. Any proposal that puts friction in the index path has to be costed
  against that number before it is drawn — PLAN.md §7.4 has the table.
- **The belts run up and outwards** from the pulleys. Above the pulley axes nothing may cross
  x = ±44,75 anywhere near the belt plane; behind it (y > 41) width is free, and so is the band
  y = 0…6 at the very front — which is why the chassis is one plate there and not a clamshell.
- **Mass is paid for 76,5 mm below the pulley axes**, where the magazine hangs. Re-run the budget
  in PLAN.md §7.7 from the STL volumes when a part changes; `massKg` and `axesToCenterOfMass`
  come out of it. Printed parts are ABS at 35 % infill, an effective 0,47 g/cm³.
- **Forces are reported, never asserted.** `report()` prints the chain from the plunger's springs
  to what is left on the paper. Every term in it has an assumed µ, so it is an estimate to be
  checked with a scale — but it is printed, so a change that quietly halves the pen force shows
  up on the next run.
- **The pen can never press harder than the belts press the bot.** On a vertical wall gravity
  holds the bot against nothing; only the belts' out-of-plane pull does, and that is
  `midPulleyToWall · m · g / drop` — 0,15 to 0,77 N over the working area. Three wall pads and
  the pen share it. Any proposal that wants more force at the pen is asking the bot to lift off
  its own pads — PLAN.md §7.12.
- **The machine holds a pen with a bayonet.** Two lugs per station on the drum, two notches in
  the collar: push in, quarter turn, the return spring seats it. It is on the drum, so the index
  drive sees none of it. A fixed ring at the collars' radius cannot be supported at all, because
  the pens' tails sweep r 31…42 at that depth — §7.11.
- **The cable is part of the geometry.** The bot is powered through the board's USB-C socket the
  whole time it runs, and the cable has to leave on x = 0: 25 g of free tail at x = 55 is
  13,5 N·mm of roll against 156 N·mm of righting moment, and it varies with how much cable hangs.
  That is what put the board **below the carousel**, a 132 × 108 plate with a ⌀93 hole in it and
  its socket at the bottom on the centre line — PLAN.md §7.9. Its outline is free in x and z only
  because its plane is 28 mm in front of the belts; that is a check, not an assumption.
- **The core has exactly one connection to ground, and it is 2,5 mm long.** Nothing can reach
  the index drive from outside: the pen shafts sweep r 31…42 at every angle over their whole
  length, and the drum's discs are hub-plus-arms, so no fixed part comes forward through them
  either. Everything the bracket carries is reacted through the mast's foot inside the chassis
  plate's own 3 mm — which is why the foot is a notch and not a grub screw, and why the index
  servo's lead leaves through the mast and not past it. PLAN.md §7.16.
- **A new body gets a solid intersection, not only a check.** `assembly.scad` catches transforms,
  `CHECKS` catches dimensions, and neither catches a new part overlapping an old one: the shell
  met the motors, the board's standoffs and the plunger's servo, and no row saw any of the three
  — PLAN.md §7.14. `intersection() { chassis(); <the other part>; }`, exported and weighed — with a
  positive control in the same run. An empty intersection proves nothing on its own: on
  2026-11-24 all five came back empty because the test file sat in the scratchpad and its
  `include <scribbler_config.scad>` had silently failed, so every body was empty.
- **Every clearance is a check, not a comment.** Adding a part means adding its line to `CHECKS`.
  The report says why each number is what it is, and three real collisions have already been
  caught by it that reading the drawing did not.
- **No check may carry a literal `4`.** Four pens is `PEN_COUNT` and nothing else. The Geneva's
  `a` and `r`, its slot bottom and the collar-to-collar chord each held the number implicitly,
  as `tan 45° = 1`, until 2026-11-23 — all four right at four stations, and all four reasons the
  model could not be asked what a sixth would cost. Same rule for the other counts:
  `ROLLER_N`, `PULLEY_TEETH`.
- Bought parts draw as measured primitives by default; the vendor meshes in `hardware/stl` are
  opt-in through `VIT_STL`, and `VIT_FIX` holds the transform onto each module's stated datum.

## Job format (SD card, `/jobs/`)

Mural-compatible, line-oriented, streamed — never loaded into RAM:

```
d<total path length in mm>
h<drawing height in mm>
<x> <y>        move (pen state as last set)
p1 / p0        pen down / up
```

Keep it compatible: a file made by Mural's web UI must plot unchanged. Extensions go in new line
types that older parsers skip, not in changed semantics.

## SVG or photo -> job (web/src/worker/)

The Jobs tab's converter (`lib/JobMaker.svelte`) writes the format above. The main thread
parses the SVG with `DOMParser` into a plain tree (`lib/svgtree.js`) - a worker has none -
and `convert.worker.js` runs `pipeline.js`: `svg.js` (elements, styles, `<use>`, simple
`<style>` rules) -> placed on the area (fit to a width %, or the file's own mm) ->
`geometry.js` (path data, transforms, curves flattened to 0.1 mm) -> outlines and
`hatch.js` fills -> `occlude.js` cuts away what later fills cover (SVG paint order; on by
default) -> clipped to the area -> straight runs thinned -> `order.js` (greedy nearest
neighbour from home, grid-indexed) -> commands, stats and a time estimate from the firmware's
speeds. Text and embedded images are skipped and reported. A photo (PNG/JPEG/WebP) is scaled to
at most 400 px and turned grey on the main thread (`imageToGray`); `raster.js` draws it as
squiggle rows - amplitude by darkness, optionally one continuous line - and shares the tail of
the pipeline (`finish()`). Written fresh: Mural's worker is GPL with an AGPL engine, so
nothing of it is taken over. Pure modules, tested with `npm test` (`node --test`); keep them
free of DOM and Svelte. Hidden-line removal is O(strokes x later fills' edges), pruned by bounding boxes.

## Conventions (house standard)

- **Project language is English** — code, comments, README, this file, commit messages — even when
  the conversation is German. Only the web UI is translated (de reference locale, en follows with
  the same keys in the same order).
- Comments explain **why**. Each file starts with a header block (`@mc`, `@author`, `@version`,
  `@created`, `@updated`) saying what the module is and what it is **not**.
- Firmware: braces on their own line, four spaces, `namespace Foo { ... }` for module interfaces.
- Web: Prettier-shaped — two spaces, single quotes, semicolons.
- Errors from the firmware: `{"error": "<code>", "errorDetail": "<untranslated>"}`; text comes from
  `err_<code>` in both locales.
- Changing the API means four places: firmware handler, `server.js`, `web/src/lib/api.js`,
  `API_ROUTES` in `vite.config.js`.
- Adding a setting means three places in `Settings` (accessors, `loadSettings()`, `fillDocument()`).
- Portal mode registers **only** the portal. `WiFi.persistent(false)` before any attempt. TX power
  set from the WiFi event handler.
- Generated assets are committed; edit the generator, not the output.

## Commands

`pio` is not on PATH; use `%USERPROFILE%\.platformio\penv\Scripts\pio.exe`.

```
npm install && npm run build      # web/ -> data/
npm run dev / npm run mock        # UI against the mock, no hardware
pio run / -t upload / -t uploadfs # the device (env seeed_xiao_esp32s3)
pio test -e native                # host tests (Kinematics, JobFormat, Planner) - needs gcc/clang on PATH
npm test                          # host tests of the SVG -> job pipeline (node --test)
python scripts/kinematics_reference.py [--check]   # regenerate / verify the reference table
python scripts/icon.py            # regenerate the icons (then copy three of them to docs/)
python scripts/pcb_setup.py [--dry-run]   # PCB layers + net classes into the running KiCad (pip install kicad-python)
openscad -o out.png hardware/scad/scribbler_geometry.scad   # pen changer: the clearance report
openscad hardware/scad/assembly.scad      # the same bot as coloured parts (-D EXPLODE=30)
"C:\Program Files\FreeCAD 1.0\bin\freecadcmd.exe" scripts/step2stl.py -- in.STEP out.stl
```

There is **no host compiler on this machine**, so `pio test -e native` cannot run here — CI does
it ([test.yml](.github/workflows/test.yml)). What can be done locally is a type check with the
cross-compiler that is installed:

```
~/.platformio/packages/toolchain-xtensa-esp32s3/bin/xtensa-esp32s3-elf-g++.exe \
    -fsyntax-only -std=gnu++17 -Wall -Wextra -Isrc src/Kinematics.cpp
```

That catches a build error but proves nothing about the assertions. For those, model the thing in
Python and check the property directly before CI sees it — that is how the bound in
`test_pen_drop_keeps_the_pose_sane` was found to be wrong on the first try.

Three traps on this machine, all hit on 2026-11-15:

- **Run `pio` from PowerShell or the VS Code terminal, not from Git Bash.** The platform's
  ESP-IDF tools refuse an MSYS environment ("MSys/Mingw is not supported"), and esptool then
  fails to install. Claude Code's Bash tool is Git Bash - use its PowerShell tool for `pio`.
- **The pioarduino platform pins PlatformIO Core 6.1.19** (its fork, `pioarduino-core`) and
  reinstalls it into `~/.platformio/penv` on a build if the installed version differs. If the
  VS Code extension has upgraded the core, that reinstall fails on Windows while PIO Home runs
  from the same environment (locked files) and leaves packages half-removed - `pio` then dies
  with `ModuleNotFoundError`. Fix: stop PIO Home (its two `python.exe ... platformio ... home`
  processes; closing VS Code would also end a Claude session running inside it), then install
  the platform's pinned list from `~/.platformio/platforms/espressif32/builder/penv_setup.py`
  (`python_deps`) with that environment's `uv pip install`. A half-installed
  `packages/tool-esptoolpy` (only `package.json`/`tools.json`) and leftover
  `.cache/tmp/pkg-installing-*` folders are safe to delete; the next build fetches them again.
- **Git dependencies need full commit hashes** - see the comment at `lib_deps`. A short hash
  only ever worked from the cache.

CI: [test.yml](.github/workflows/test.yml) runs the host tests on every push;
[release.yml](.github/workflows/release.yml) builds both images on `main` (edge pre-release)
and on `v*` tags (stable release + flashing page).

## Licence and attribution

Kinematic model, mechanics and job format follow nikivanov/mural (CC BY-NC 4.0). Keep the
attribution in the README and in the header of `Kinematics.*`. Any code taken over from Mural's web
worker must say so in its header.
