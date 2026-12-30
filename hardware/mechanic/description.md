# Scribbler mechanic, version 1.0

A wall-hanging pen plotter on two belts with a turret for six pens. This file describes the
machine: what to print, what to buy, how to put it together, and why the parts are the way they
are. To change the design, read [CLAUDE.md](CLAUDE.md) as well.

![The machine without its cover](images/assembly.png)

A Geneva drive on a continuous-rotation servo turns the drum by one pen per turn. A second servo
pushes the active pen 8 mm to the wall, a spring pulls it back. Two steppers wind the belts. The
principle follows [nikivanov/mural](https://github.com/nikivanov/mural), the parts are our own.

**Read this first:** the machine weighs about 1.1 kg (calculated) and hangs above people's heads.
Fit the safety cord and the belt stops, let nobody stand underneath, and have someone with the
right expertise check the design and the suspension before use.

## Contents of this folder

| Path | What |
|---|---|
| `build.py` | exports all printed parts to `print/` and checks the meshes |
| `scad/` | the source: one OpenSCAD file per printed part, shared dimensions in `config.scad` |
| `scad/assembly.scad` | the whole machine with bought parts, for looking at |
| `vitamins/` | bought parts as STL and STEP, see [vitamins/README.md](vitamins/README.md) |
| `print/` | generated STLs, not in git |
| `3d-build/` | sources of the interactive model on claude.ai, see [3D-BUILDS.md](3D-BUILDS.md) |
| `images/` | pictures for this file |

"Rear" is the side towards the wall, "front" is the side towards the room. Left and right are seen
from the room.

## Numbers the firmware needs

Read or calculated from the model, not measured on the machine. The names are those of
`Kinematics::Geometry` in `src/Kinematics.h`, whose defaults are still Mural's.

| Value | This machine | Default in the firmware |
|---|---|---|
| `pulleyAxisDistance` | 128 mm | 89.5 mm |
| `midPulleyToWall`, belt centre to wall | 36 mm | 41 mm |
| `penBelowAxes` | 0, the active pen sits on the line between the pulley axes | 0 |
| `massKg`, six pens and cover, plastic taken as solid | about 1.1 kg, weigh it | 0.55 kg |
| `axesToCenterOfMass` | about 33 mm | 10 mm |
| Pen stroke | 8 mm | |
| Lift lever from straight down | 11 degrees forward raised, 13 degrees back drawing, 70 degrees forward for service | |

## Building the STLs

```
python build.py              # everything that is out of date
python build.py deck tower   # only these
python build.py --list       # parts, quantities and materials
python build.py --pen 9.5 11.5
```

1. Install OpenSCAD. Version 2021.01 works and takes some minutes, a current development snapshot
   should need seconds. The script finds it in the usual places, otherwise use `--openscad` or the
   environment variable `OPENSCAD`.
2. Put [BOSL2](https://github.com/BelfrySCAD/BOSL2) as a folder named `BOSL2` into the OpenSCAD
   library folder (File > Show Library Folder). Version 1.0 was built with commit e3d3317 of 18
   December 2026.

The parts come out the right way round for printing. Opening a file in OpenSCAD and exporting it
with F6 does the same. View `assembly.scad` with F5 only.

## Printed parts

| STL in `print/` | Quantity | Material | Printing |
|---|---|---|---|
| `tray` | 1 | ABS, light grey | Floor down, no supports, wide brim, warm closed chamber |
| `deck` | 1 | ABS, light grey | Visible side down, no supports, wide brim |
| `cover` | 1 | ABS, light grey | Front plate down, no supports, wide brim, 4 walls, layers of 0.2 mm or less |
| `tower` | 1 | ABS, light grey | Foot down |
| `driver` | 1 | ABS, light grey | Crank arm down, a small support under the hub |
| `sleeve` | 6 | ABS, light grey | Upright, thread down, small supports only under the tongue. One first |
| `axle_collar` | 1 | ABS, light grey | Side without the nut slot down |
| `roller_spacer` | 2 | ABS, light grey | Wide side down, fine layers, print spares |
| `roller_cap` | 2 | ABS, light grey | Closed side down, on the same bed surface as the deck |
| `lever` | 1 | ABS, orange | As exported, so that the blade flexes along the print lines |
| `belt_stop` | 2 | ABS, orange | Closed side down |
| `retaining_ring` | 6 | ABS or PETG, orange | Flat, perimeters instead of infill, print spares |
| `display_clamp` | 2 | ABS, orange | Flat side down |
| `drum_body` + `drum_numbers` | 1 | ABS, black + red | Geneva wheel down, no supports in the bores |
| `union_nut_1` to `_6`, `_body` + `_numbers` | 1 each | ABS, black + red | Closed side down |
| `pen_insert_9_5` | 1 per pen | TPU 95A | Narrow end down, slowly, little retraction, brim |

**Try these first**, in `print/test_pieces/`: `ballast_test` before the cover. `horn_test` and
`horn_test_lift` have been printed and both horns fit; they are only needed again for other servos.
Measure the display module before printing the cover.

**Parts from the first print, before 29 December 2026:** deck, tray, tower and the six union nuts
are replaced by version 1.0. Deck and tray only fit each other in the same version. The rest stays.

## Parts to buy

For one machine with six pens.

### Already in stock

| Part | Needed | Used for |
|---|---|---|
| Stepper motor 17HS08-1004S | 2 | Belts |
| Solid shaft 6 x 140 mm, M4 thread at one end | 1 | Drum axle, cut to 57.5 mm |
| Flanged bronze bushing 6 x 8 x 8 mm, flange 10 x 1 mm | 2 | Drum |
| Neodymium disc magnet 6 x 3 mm | 14 | 6 drum, 4 deck, 4 cover |
| Square nut M3 (DIN 562) | 1 | Axle collar |
| Hex nut M12 | 5 | Coarse thread M12 x 1.75. 4 as ballast, screwed onto studs in the cover, 1 on the safety cord |

### Probably in stock, not confirmed

| Part | Needed | Used for |
|---|---|---|
| Scribbler board, assembled, with XIAO ESP32-S3 Plus and two TMC2240 (`../pcb`) | 1 | Control |
| Display 1.5 inch SH1107, I2C, 128 x 128 | 1 | Cover |
| 4-pin cable with JST plug, about 250 mm | 1 | Display, check the pin order of GND and VCC |
| Felt-tip pens, 8 to 12 mm barrel | 6 | Drawing. The insert is preset for 9.4 and 9.5 mm |
| Heat-set insert M3 x 4 mm, for a 4 mm hole | 14 | 8 tray, 4 lift tower, 2 roller caps |

### To buy: drive and electronics

| Part | Needed | Used for |
|---|---|---|
| Servo MG90S, 360 degree continuous version, with cross horn | 1 | Turret |
| Servo MG90S, 180 degrees, with cross horn | 1 | Pen lift |
| Linear Hall sensor DRV5055A4QLPG (TO-92) | 1 | Detects stations and pen 1 |
| Ceramic capacitor 100 nF | 1 | Right at the Hall sensor |
| GT2 pulley, 16 teeth, 5 mm bore, for 6 mm belt | 2 | Motors |
| GT2 belt, 6 mm wide, open, steel or glass-fibre reinforced | 10 m | Suspension |
| Ball bearing 623ZZ, 3 x 10 x 4 mm | 2 | Idler rollers |
| microSD card | 1 | Board |
| USB-C PD power supply, 65 W, with 3 m cable | 1 | Power |
| Servo extension cable, 15 cm | 1 | Lift servo, its own cable is too short for the way past the drum |

### To buy: screws and small mechanical parts

| Part | Needed | Used for |
|---|---|---|
| Button head screw M3 x 8 (ISO 7380-1) | 4 | Belt stops |
| Countersunk screw M3 x 8 (ISO 10642) | 20 | 8 motors, 8 deck, 4 lift tower |
| Countersunk screw M3 x 16 (ISO 10642) | 2 | Idler rollers, from behind through the deck |
| Countersunk screw M4 x 12 (ISO 10642) with nylon patch (DIN 267-28) | 1 | Axle, wall side. A plain screw works too, with 10 mm of 0.2 mm nylon fishing line along the thread |
| Set screw M3 x 6, cup point (ISO 4029) | 1 | Axle collar |
| Button head screw M2 x 6 | 8 | 4 board, 4 display clamps |
| Self-tapping screw for plastic 1.7 x 6 mm, pan head up to 3.2 mm | 4 | Servo horns: 2 driver, 2 lift lever. The centre screws come with the servos (turret 1.8 x 5, lift M2.5) |
| Countersunk screw M2 x 10, head 3.8 mm (ISO 7046 or ISO 14581) | 4 | 2 turret servo, 2 lift servo |
| Lock nut M2 with nylon ring (DIN 985) | 4 | 2 turret servo, 2 lift servo |
| Washer M6, 12 x 1.6 mm (ISO 7089) | 2 | Axle, on both sides of the drum |
| Wave spring washer M6 (DIN 137 B) | 1 | Brakes the drum |
| Dowel pin 4 h8 x 10 mm (ISO 2338) | 1 | Geneva driver |
| Compression spring, 0.4 mm wire, 5.4 mm outer diameter, 53 mm long, 0.09 N/mm (RS PRO 821-318) | 6 | Pen return |
| Self-adhesive PTFE glide, 20 x 6 mm | 4 | Slides on the wall |

### To buy: hanging and safety cord

| Part | Needed | Used for |
|---|---|---|
| Wall hook with anchor, rated 25 kg or more | 2 | Belts. Choose anchors to suit the wall |
| Closed screw eye with anchor, 8 to 12 mm inner diameter, rated 25 kg or more | 2 | Safety cord |
| Braided polyamide cord, 2 mm, breaking load 50 kg or more | 5 m | Safety cord |
| Elastic cord, 6 mm | 0.5 m | Softens the jerk |
| Fender washer M5 x 25 | 1 | Stop on the safety cord |

### Filament

Net weight without brim, supports and failed prints. Calculated as solid plastic, so a print with infill needs less.

| Material | Net weight |
|---|---|
| ABS, light grey | about 425 g |
| ABS, orange | about 12 g |
| ABS, black | about 66 g, drum and six union nuts |
| ABS, red | less than 1 g, station numbers on drum and union nuts |
| TPU 95A | about 17 g |

### Consumables

- Super glue, gel type, for magnets, Hall sensor and dowel pin. Screws need no glue. Do not use anaerobic threadlocker, it can crack ABS
- Plastic-safe grease (PTFE or silicone)
- Fine machine oil
- 15 cable ties, 2.5 mm wide (up to 3.6 mm fits), hook-up wire and heat-shrink tubing

Buy a few spares of the small screws, inserts and springs. The Hall sensor type is a suggestion for the 3.3 V supply.

## Assembly

### Prepare the printed parts

1. **Heat-set inserts**, at about 240 °C, slowly and straight, in a ventilated room: eight into the
   screw posts of the tray, four into the foot of the tower from below, one into each roller cap.
   Press the caps onto a flat metal surface right afterwards, see "Deck and idler rollers".
2. **Drum:** try a sleeve in each bore, it must slide by its own weight. Smooth slots and locking arcs.
3. **Axle:** cut the shaft to 57.5 mm (57 to 58) measured from the threaded end. Clamp it in soft
   jaws and wear safety glasses. Hardened shafts need a cutting disc. Deburr, a burr scratches the
   bushings. File a flat 2.5 to 8 mm from the cut end, about 0.4 mm deep.
4. **Servo horns:** cut and drill both as described under "Servo horns".

### Tray

1. Degrease the four recesses and stick in the PTFE glides.
2. Solder three wires to the Hall sensor (3.3 V, GND, output) with 100 nF between 3.3 V and GND right
   at it. Glue it in with the marked side towards the drum. Lead the wires between the two ribs into
   the groove, under the four lips, and tie them to the three clips.
3. Ream the axle socket by hand with a 6 mm drill bit, 13 mm deep at most. Press the axle in with
   the thread towards the wall until it seats. Fit the M4 x 12 countersunk screw from the wall side,
   lightly: about a quarter turn once the head sits. The head must lie below the wall face.
4. Screw on the board with four M2 x 6, headers to the front and USB-C at the bottom. Finger-tight,
   they cut into the plastic. Plug in USB cable and SD card once as a test.

### Deck

1. Glue four magnets flush into the round pockets, all with the same side to the front.
2. Push the two M3 x 16 countersunk screws through from behind and screw the spacers on from the
   front until tight. The heads must not stand proud, otherwise the motors do not sit flat.
3. Motors from behind, connectors down, with four M3 x 8 countersunk screws each from the front.
4. Turret servo (360 degrees) from behind, two M2 x 10 from the front, lock nuts behind.
5. Tower onto the front with four M3 x 8 countersunk screws from behind. Slide the lift servo
   (180 degrees) in from the open side, two M2 x 10 from the lever side, lock nuts behind the flange.
   Pass its plug through the shaft beside the tower.
6. Pulley and bearing go on together, with the bearing between the flanges of the pulley. The plain
   collar faces the front, the belt centre sits 8 mm in front of the motor face, which is 4 mm in
   front of the deck. One set screw on the flat of the motor shaft. Screw on the roller caps with a
   2.5 mm hex key and stop as soon as they touch the bearing, which must turn easily.
7. Tie down the cables, see "Wiring". Pull the display cable through the slot at the lower left.

### Drum

1. Mark the polarity on six magnets. Glue five in flush at the rear with the same side out, the one
   at the dot reversed: it marks pen 1.
2. Press in the two bushings, flanges outwards, with the axle as a mandrel. One drop of oil each.
3. Wear safety glasses. Put a spring into each pocket and slide the sleeve in, so that the free end
   of the spring sits in its tongue. Compress it and push a retaining ring into the groove from the
   side until it clicks. Every sleeve must spring back by itself.
4. Slide in the pen inserts, narrow end first, and turn on the union nuts by one turn. The number on
   the nut matches the number on the drum.

### Putting it together

1. Stand the deck upright at the lower edge of the tray and plug everything in. Fold the slack beside
   the board, not below the drum. Lower the deck, press lightly until the lip sits all around, then
   start all eight M3 x 8 countersunk screws before tightening any.
2. **Driver:** press in the dowel pin with a drop of super glue. Fix the horn in the pocket with two
   1.7 x 6 screws. Press the driver onto the turret servo with the crank down, secure it with the
   servo's 1.8 x 5 screw. Grease locking disc and pin.
3. **Drum:** wave washer, M6 washer, drum with station 1 up, M6 washer, axle collar with square nut
   and set screw. The locking arc slides over the locking disc of the driver. Hold the collar against
   the drum with light pressure, set screw to the right, and tighten. Pull hard: it must not slip.
   The drum must turn with light braking and must not coast.
4. **Lever:** fix the horn in the pocket with two 1.7 x 6 screws. Move the lift servo to 90 degrees,
   fit the lever leaning slightly forward and secure it with the servo's M2.5 screw.
5. Turn the drum by hand once around, nothing may rub. Then test without pens and belts: index only
   while the lever is up, about 3 s per turn, all six stations once.
6. **Pens:** cap off, slide the pen in until the tip touches the tray, pull it back 3.5 mm and
   tighten the nut while holding the pen at its tip. The station at the lower outside is easiest to
   reach. Each tip then rests 8 mm from the wall.
7. **Cover:** slide the display between the rails, centre the image in the window, fix it with two
   clamps and four M2 x 6, finger-tight. Fit the ballast nuts, see "Hidden ballast". Glue in four
   magnets after checking at the deck that they attract. Plug in the display, lay the cable loop
   behind the partition and slide the cover on.

### Hanging it up

1. Two people. Lay the belts with the teeth to the pulley, between pulley and roller and down on the
   outside. Loop the outer ends onto two level wall hooks.
2. With the cover on, all four glides must touch the wall. If the lower edge lifts, do not draw, see
   "Hidden ballast".
3. **Belt stops:** turn two M3 x 8 button head screws into each. Let out the belt as far as in the
   opposite lower corner of the picture, clamp the stop 100 mm below the roller, teeth into the gaps.
   Pull hard: it must neither slip nor fit between pulley and roller.
4. **Safety cord:** one screw eye centred above the picture, level with the hooks, the second just
   beside one of the hooks. Tie 200 mm of elastic cord to the eye of the machine and the polyamide
   cord to its other end. Lead it through the middle ring, then the side ring, and hang an M12 nut on
   the end.
5. Drive to the corner where most cord is out. 50 mm before the middle ring, on the weight side, knot
   the fender washer into the cord on both sides. It must not fit through the ring, and the cord must
   touch neither belts nor turret.

## Wiring

Sockets as on the board in `../pcb` and in `src/Board.h`:

| Cable | Socket | Position on the board |
|---|---|---|
| Left motor | J3 | Top left |
| Right motor | J2 | Top right |
| Turret servo | J4, SERVO1 | Group of four on the right |
| Lift servo | J5, SERVO2 | Group of four on the right |
| Display | J10 | Left, upper. Check the order of GND and VCC |
| Hall sensor | J8 | Left, lower. GPIO10, which is on ADC1 |

J4 for the turret is planned in `Board.h` but not used by the firmware yet.

### Cable routing

The deck can be wired completely on the bench. Then plug everything in at the board and close the housing.

![Cables on the rear of the deck](images/cable_clips.png)

The picture shows the rear of the deck, so left and right are swapped. "Right" in the text means right when seen from the room side.

- **Clips:** half cylinders with a groove for the cable and a 4 x 2 mm tunnel for a cable tie (up to 3.6 mm wide). Pass the tie through first, then lay in the cable. The deck has 12 clips, the tray has 3.
- **Motors:** three clips on each side, down to the two upper sockets.
- **Lift servo:** the cable goes through a 4 x 9 mm shaft right beside the tower and down through the deck. A 3-pin servo plug (7.7 x 2.6 mm) fits through. Then one clip, then between the guard and the right motor, then together with the right motor cable through two clips, then two clips of its own.
- **Guard:** only 3.3 mm are left between the opening and the corner of the right motor. The thin curved wall keeps the cable off the drum. The gap is 2.1 mm wide, so the flat servo cable stands on edge there. The plug joint of the extension does not fit, place it before or after the guard.
- **Extension:** the lift servo needs about 35 cm of cable (estimated), so plan with a 15 cm extension.
- **Turret servo:** two clips below the servo. They work whichever end of the servo the cable leaves.
- **Display:** one clip below the slot.
- **Free length:** leave about 120 mm after the last clip of each cable. Then the deck can stand upright at the lower edge of the tray while you plug in. When closing, fold the slack beside the board, left and right, not below the drum.
- **Sockets:** motors at the two upper ones, servos in the group of four on the right, Hall sensor and display on the left.
- **After closing:** turn the drum by hand once around. Nothing may rub.
- **No clip right below the shaft:** a clip there would lower the calculated strength of the deck at the safety eye from 2.1 to 1.2 (target 2). Do not add one.

#### Hall sensor cable

The sensor sits in the tray, so its cable stays in the tray too. **Up to the edge of the drum, nothing may stand above the floor plate: the pen tips pass only 1 mm above it.** The tray has two ribs that lead the wires down the sensor post, a groove 5 mm wide and 2.5 mm deep with four small lips, and three clips up to the board. Use three thin wires side by side, up to about 1.3 mm each.

A tray printed before 29 December 2026 does not fit this deck, which has a lip and a different outline.

## Operation and service

### Hall sensor, indexing and homing

One linear Hall sensor in the tray detects every station and pen 1. There is no sensor at the driver.

- **Magnets:** six 6 x 3 mm magnets at the rear of the drum. Five have the same polarity, the one at the dot is reversed. It sits opposite pen 1, because the sensor sits below the axle.
- **Sensor:** DRV5055A4 (TO-92) on 3.3 V, 100 nF right at the sensor. The board reads it on GPIO10, which belongs to ADC1. ADC2 would not be reliable together with Wi-Fi.
- **Signal (calculated):** 1.65 V without a magnet. At rest about 0.9 V above or below that, 0.4 to 1.5 V depending on the air gap. Which direction is pen 1 depends on how the magnets are glued in and is measured once. Threshold: 0.24 V away from the measured idle voltage, with some hysteresis.

**Indexing:** the sensor does not see the crank, but the magnet edge is enough. It comes about 45 degrees before the crank pin leaves the slot. The crank then travels another 165 degrees, about 1.4 s at 3 s per turn, and stops in the middle of the 240 degree dwell. Then switch the servo signal off completely so that the servo does not creep.

**Homing after power-up:**

1. Lift the pen and wait until it is up.
2. Turn slowly, always in the same direction. A signal that is already present at the start does not count. The crank position is known only once the signal disappears and comes back.
3. The time between two new edges is one full turn. Stop time = 165/360 of that time.
4. Keep indexing until the edge with the reversed polarity arrives: that is pen 1. Stop after the stop time.

If no new edge arrives within 6 s, switch the servo off and report an error. If the signal disappears while drawing, lift the pen and home again.

**Checked** in 3000 calculated cases (with 2 mm magnets and 0.19 V; the threshold was raised in the same ratio, so the switching points stay the same): 2 to 4.5 mm between magnet and measuring point, ±0.7 mm offset, ±40 % servo speed, overrun up to 0.12 s. The crank always stopped in the dwell, between 292 and 456 degrees with a fixed stop time and between 357 and 407 degrees with a measured one. 240 to 480 degrees are allowed, the target is 360. This has not been measured on real hardware yet.

### Taking off the drum

The drum can be pulled off to the front with all pens in it. The lift lever has to swing up out of the way first. In the old tower it hit the roof at about 30 degrees, and it needs at least 55. The roof now ends 65 mm from the wall (`roof_end` in `tower.scad`), so the lever has room up to 90 degrees.

![Lever in the service position](images/drum_removal.png)

1. Finish the pen change, so that the crank stands in its dwell. Then switch off the turret servo.
2. Hold the machine or take it off the wall, then pull off the cover. The ballast comes off with it.
3. Move the lift servo to the service position: lever about 70 degrees up from straight down, that is about 60 degrees further than its normal raised position. **Only with the cover off**, from about 20 degrees on the lever would hit it. In the firmware this should be a separate command, never part of drawing or homing.
4. Loosen the set screw of the axle collar with a long 1.5 mm hex key. Take off collar and M6 washer.
5. Pull the drum straight off along the axle. The two washers behind it stay on the axle.
6. After refitting, set the braking as described above, move the lever back and home the drum.

- **Set screw to the right:** turn axle and collar so that the screw points to the right (seen from the room side). There it lies between two pens and the hex key gets in. Pointing up it would sit behind the active pen. To turn an axle that is already fitted, loosen the M4 screw on the wall side.
- **Clearance (calculated):** 4.4 mm between lever and drum in the service position. Only 0.45 mm between drum and driver, so do not tilt the drum while it is still on the axle.
- **Older tower:** saw off the front tip of the horizontal 3 mm plate above the lever. Cut it 33 mm above the underside of the tower foot, but leave a strip 4 mm wide standing beside the upright cheek. The piece that comes off is about 7 mm wide and 15 mm long.

## Design notes

### Axle and retaining rings

- **Axle:** solid 6 mm shaft, cut to 57.5 mm. The existing M4 thread points to the wall, where the M4 x 12 countersunk screw holds it as before.
- **Axle collar:** sits on the room side and clamps with an M3 x 6 set screw in an M3 square nut (DIN 562, 5.5 x 5.5 x 1.8 mm). The nut slides into its slot from the front. An M6 washer goes underneath.
- **File a flat:** 2.5 to 8 mm from the plain end, about 0.4 mm deep. The round rim in front of it retains the collar if the screw loosens.
- **Locking:** no glue. The set screw cuts into the plastic in front of the nut (`grip_hole`, 2.8 mm) and turns stiffly. The M4 screw has a nylon patch (DIN 267-28). Without one, lay 10 mm of 0.2 mm nylon fishing line along its thread.
- **Set the braking:** hold the collar against the drum with light pressure, then clamp it. This preloads the wave washer without the axle length having to be exact.
- **Retaining ring:** 1.8 mm thick and open by a good third. It is pushed into the groove from the side. The load during fitting is only calculated (safety factor about 2.9 in ABS). PLA is more brittle and not recommended.

### Hidden ballast

Two printed M12 studs inside the cover, left and right above the display, carry **two M12 nuts each, four in total**. The second nut locks the first, no glue is needed. They replace the M8 ballast bolt and its washers. From outside nothing is visible.

- **Why four:** the machine has to press its lower edge against the wall. That depends on how far the centre of mass sits in front of the belts. Values as calculated on 26 December 2026 for a full set of pens:

| Version | Moment in front of the belt plane |
|---|---|
| Previous version, M8 x 100 bolt and two washers | about 4000 g·mm |
| Four M12 nuts | about 4500 g·mm |
| Two M12 nuts | about 2900 g·mm |
| Cover taken off | about -2700 g·mm, the lower edge can lift |

**Check this on the machine.** A new calculation for version 1.0 (30 December 2026) from the masses in
the 3D build and a belt plane 36 mm from the wall gives only about 400 g·mm with the cover and about
-6800 g·mm without it. The difference to the table has not been explained. So the reserve may be
close to zero. Hang the machine up with the cover on and see that the lower glides press against the
wall before trusting it. More weight at the front of the cover helps.

- **Print `ballast_test.scad` first.** It is one stud on a small plate. Two nuts must turn on by hand down to the plate. If the thread is too tight, lower `ballast_d` in `config.scad` by 0.1 mm. If the nuts wobble a lot, raise it by 0.1 mm.
- **Thread:** M12 x 1.75, the usual coarse thread. The outer size is 11.6 mm instead of 12 mm, as clearance for ABS. The studs are 23 mm long, enough for two nuts up to 10.8 mm thick. Nuts with 18 or 19 mm across flats both fit.
- **Printing:** the studs stand upright on the front plate and need no supports. Use layers of 0.2 mm or less and 4 walls. The 3.2 mm bore gives the slicer more walls, so the studs come out solid.
- **Fitting:** turn the first nut on by hand until it sits on the plate. Lock the second one against it with a 19 mm socket (18 mm for ISO 4032 nuts) held in your hand, without a ratchet. About 1 Nm is enough, the thread is plastic.
- **Clearance (calculated):** 2.5 mm between the ballast nuts and the union nuts of the turning drum.
- **Changing pens:** the ballast now comes off with the cover. Hold the machine while the cover is off and never draw without it.

### Pen inserts

`pen_insert.scad` is preset for 9.4 mm (Staedtler Lumocolor) and 9.5 mm pens. One version fits both. For other pens set `pen_d` to the thickest pen of that size.

- **Light hold:** four pads inside the insert press on the pen while the nut is still loose. The wall is thinner outside behind the pads, so it bends like a leaf spring. The pads touch the pen about 53 to 56 mm behind its tip.
- **Force (estimated):** about 3 to 4 N to push the pen through, that is the weight of 300 to 400 g. Depending on the TPU and the print, 1 to 8 N are possible.
- **Adjusting:** change `grip` by 0.05 mm. Larger holds tighter, 0 has no light hold at all.
- **Try it:** put the insert into its sleeve before you test, only there do the pads have something to push against.
- **Clamping:** the nut pushes the insert up to 1.2 mm towards the wall while it tightens. A pen that is only held lightly can move with it, so hold it at the tip while tightening.
- **Printing:** narrow end down, slowly, little retraction, with a brim. 4 walls, solid. Trim strings in the slits.

### Deck and idler rollers

The deck prints with its visible side on the bed, without supports. The surface takes on the texture of the bed. The front edge has a 45 degree chamfer instead of a rounding.

**Screws:** the eight housing screws and the four tower screws are M3 x 8 countersunk (ISO 10642) and sit flush. The housing screws go in from the room side, the tower screws from the wall side. The countersinks are 6.4 mm wide at 90 degrees. Start all screws before you tighten any, the cones centre the deck. 4 mm of thread sit in the heat-set inserts.

The deck used to have two raised bosses with heat-set inserts for the rollers. Now each roller sits on its own screw, from the wall side to the room side:

1. M3 x 16 countersunk screw through the deck from behind. Its head sits flush in the motor recess, the motor keeps it from falling out.
2. `roller_spacer.scad`, screwed on until tight. The screw cuts its own thread in it, so it holds the screw until the nut is on.
3. Ball bearing 623ZZ.
4. `roller_cap.scad` with an M3 x 4 heat-set insert. The cap is the nut, so there is no separate hex nut and nothing that can slip off. Tighten it finger-tight with a 2.5 mm hex key, the bearing must turn easily.

- **Assembly order:** fit screws and spacers before the motors. Pulley and bearing go on together, with the bearing held between the flanges of the pulley. The bearing does not fit past the pulley afterwards.
- **Insert in the cap:** melt it in at about 240 °C, slowly and straight. Then press the cap onto a flat metal surface, so that the insert ends flush with the narrow collar. Insert and collar then touch only the inner ring of the bearing. Trim off squeezed-out plastic. The cap must still measure 8 mm or less across, otherwise it rubs on the pulley.
- **Locking:** no glue. The last 3.2 mm of the screw cut into the 2.8 mm hole behind the insert (`grip_hole`), so the cap turns stiffly like a lock nut. Stop as soon as the cap touches the bearing. If it turns easily all the way, use 2.7 mm.
- **Clearance (calculated):** 0.5 mm between cap and pulley collar, 0.4 mm between the wide part of the cap and the bearing, 0.8 mm between screw end and the bottom of the hole, 0.2 mm between screw head and motor. The plate is 1.8 mm thick under the screw head, so do not overtighten.
- **To replace a screw**, the motor has to come off.

### Servo screws

Both servos are held by two M2 x 10 countersunk screws each, with M2 lock nuts (DIN 985, nylon ring) behind the servo flange. The 10 mm include the head.

- **Lock nuts:** 4 mm across flats and 2.8 mm thick, nylon ring away from the servo. The screw stands about 0.7 mm out of the nut (calculated). Hold the nut with a 4 mm spanner or pliers. No glue needed.
- **Turret servo:** screws from the front of the deck. The countersinks are on the print bed and need no supports.
- **Lift servo:** screws from the lever side of the tower. Fit them before the lever.
- **Heads:** the countersinks are made for 3.8 mm heads (ISO 7046 or ISO 14581). They almost touch the servo openings, so the rim may print open there. That does no harm, the rest of the cone holds the head.

### Servo horns

The two servos have different horns, so driver and lever have different pockets. The horns are screwed in, not glued. The long arms fit snugly and carry the torque.

![Horns in driver and lever](images/servo_horns.png)

#### Turret servo, `driver.scad`

- **Status:** the horn fits, checked with the printed test piece `horn_test.scad`.
- **Cut the horn:** cut both long arms through the middle of their **second** holes, about 8.5 mm from the centre (9 mm at most). At the third hole they would break through the flat side of the hub. Both short arms stay whole.
- **Holes in the horn:** drill the outer holes of the short arms, 15 mm apart, from 1.2 to 1.8 mm.
- **Position on the servo:** `horn_face` = 12.9 mm, from the front face of the servo flange to the outer face of the arms (measured as just under 13 mm). In the model the driver can sit up to 0.6 mm closer to or further from the wall without touching the drum. At 1 mm it touches.
- **Raised part:** the middle of the horn stands 1 mm above the arms, 8 mm wide and 10 mm long along the long arms (`horn_hub_d`, `horn_hub_l`, `horn_hub_h`). It has its own recess, so the horn rests on its short arms.

#### Lift servo, `lever.scad`

- **Status:** the horn fits, checked with the printed test piece `horn_test_lift.scad`. All sizes are the `lift_...` values in `config.scad`.
- **Which long arm:** the long arms differ: one has 7 holes and is about 18.5 mm long, the other has 6 holes and is about 16 mm long. The arm with 7 holes belongs on the side marked 7 of the test piece and is the one the lever uses.
- **Measured:** 13.2 mm from the front face of the servo flange to the outer face of the arms (`lift_face`), arms 2.1 mm thick, raised ring 7 mm wide and 0.5 mm high on the outer face (`lift_hub_d`, `lift_hub_h`), 3.5 mm between horn and servo housing.
- **Cut the horn:** cut the arm with 7 holes through the middle of its **fourth** hole, about 11.2 mm from the centre (11.6 mm at most). Leave whole the short arm that points right when this long arm points down, seen from the servo side (the side with the splines). Cut the other two arms through the middle of their innermost holes, about 4.5 mm from the centre and 5 mm at most. The tower roof and the flexing blade leave no room for them.
- **Holes in the horn:** drill the outer hole of the short arm (6.5 mm from the centre) and the third hole of the long arm (9.1 mm from the centre) out to 1.8 mm.

#### Both horns

- **Fit:** `horn_fit` in `config.scad` is the clearance over both sides, 0.3 mm. It applies to both pockets.
- **Screws:** self-tapping screws for plastic, 1.7 x 6 mm, pan head up to 3.2 mm wide. Two in the driver, two in the lever. With the 2 mm arm, 4 mm of the thread sits in the plastic. The pilot holes are 5 mm deep.
- **Pilot holes:** 1.4 mm (`horn_pilot`). Printed holes come out tight, so clear them with a 1.4 mm drill bit by hand. If the screw goes in very hard, use 1.5 mm.
- **Centre screw:** use the screws that come with the servos: 1.8 x 5 mm with a 3.2 mm head in the driver, M2.5 with a 4 mm thread and a 4.2 mm head in the lever. The bores (`horn_bore` and `lift_bore`, 5.4 mm) are open down to the horn, so the head sits on the horn and a screwdriver up to 5 mm wide fits through. The centre screw holds the horn on the servo, the self-tapping screws hold driver and lever on the horn.
- **Order:** screw the horn into the part first, then push the part onto the servo and secure it with the centre screw.
- **Clearance (calculated):** screw heads 1.2 mm high leave 0.8 mm to the turret servo (2 mm measured between horn and servo) and 2.3 mm to the lift servo (3.5 mm measured).

### Two-colour drum

The station numbers are a separate body that fills its recesses flush: red numbers in a black drum. They are 5 mm high and sit close to the axle, where the union nuts do not hide them. They lie on the print bed.

- **Tool changer:** load `drum_body.stl` and `drum_numbers.stl` together as one object with two bodies, both are already in the right position.
- **By hand:** the numbers only take up the first three layers of 0.2 mm, everything above is black. Set the first layer to 0.2 mm too, or adjust `number_depth` in `drum.scad` to the height of your first three layers.

### Numbered union nuts

Each nut shows its number six times in a ring around the pen, 4.6 mm high. The numbers lie on the print bed and are flush with the surface.

![Numbered nuts](images/union_nuts.png)

- **Tool changer:** `print/` has two files for each number. Load each pair as one object with two bodies, they are already in the right position.
- **Look:** `number_count` in `union_nut.scad` changes how often the number appears (4 to 6).
- **By hand:** the numbers only take up the first three layers of 0.2 mm.
- **Assembly:** the number on the nut has to match the number on the drum, because pen 1 is the one with the reversed magnet.

### Wall glides

Four self-adhesive PTFE glides, 20 x 6 mm, sit in 4.5 mm deep recesses on the wall side and stand 1.5 mm proud. The machine keeps its previous distance from the wall.

- **Pads:** the recesses are deeper than the 3 mm floor, so the tray has raised pads inside. The calculated clearance to the motors and to the rear of the control board is 0.8 mm. Trim any solder tails or wires on the rear of the board at the lower pads.
- **Position:** the lower pair sits 3 mm lower and the upper pair 1 mm lower than before, so that the larger recesses stay clear of the air slots and the edge.
- **Other sizes:** set `glide_d` and `glide_t` in `config.scad` (thickness 2.5 to 6 mm including adhesive). Depth and pads follow.
- **Printing:** the ceilings of the recesses bridge 20 mm without supports. Check that they are flat before gluing.

### Geneva drive

Four tight spots of the old version have been eased. The centre distance is still 52 mm.

| Spot | old | new |
|---|---|---|
| Clearance below the pin tip | 0 mm | 0.8 mm |
| Clearance at the slot bottom | 0.2 mm | 1.2 mm |
| Clearance between locking disc and wheel | 0.9 mm | 1.6 mm |
| Locking disc at the horns | full radius | tapers off (offset 0.3 mm) |
| Slot width | 4.4 mm | 4.6 mm |
| Locking arc of the drum, radius | 13.4 mm | 13.5 mm |
| Widening at the slot mouth, per side | 0.8 mm | 1.2 mm |

Set `drive_clearance = false` in `config.scad` to get the old version back.

**Checked** in a planar contact simulation with friction: friction coefficient 0.15 to 0.5, 30 to 100 rpm, 2 to 20 Nmm braking torque, 0 to 0.15 mm oversize per surface, centre distance up to ±0.2 mm. The servo torque was limited to 120 Nmm. All 72 runs over two steps each went through. At the tightest corner (0.1 mm oversize and centre distance 0.2 mm too small) the limited torque was used up, there is no reserve there.

**Not checked:** tilting of the drum, wear, heat and the real servo. The calculated play at rest is about ±0.64 degrees, roughly ±0.3 mm at the pen (old: ±0.25 mm).

Allow about 3 seconds per turn when indexing, and grease the locking disc and the pin.

### Control board

- **Position:** components face the front, USB-C at the bottom centre, SD card to its left when seen from the front.
- **Fixing:** four M2 x 6 screws straight into the plastic, 1.7 mm core hole.
- **Clearance:** 1.3 mm between the USB socket of the XIAO and the servo, 7.8 mm from the tallest capacitor to the deck. 10.4 mm remain above the pin headers for plugs and cable bends.
- **Thickness:** 1.6 mm. An early STEP export of the board showed 2.54 mm, that was wrong.
- **XIAO:** its own USB socket cannot be reached with the housing closed.

### Tray and deck

- **One outline:** tray and deck share `body_outline()` in `config.scad`, so the shoulders behind the cover run through to the wall side.
- **Overlapping edge:** a lip on the deck, 1.2 mm thick and 1.8 mm high, reaches over a 2 mm step in the wall of the tray. Outside both are flush. The clearance is 0.2 mm at the side and at the end of the lip, so the deck rests on the inner part of the wall and on the screw posts. Change it with `lap_h`, `lap_t` and `lap_gap`.
- **Printing:** neither the step nor the lip needs supports. Remove brim and any elephant's foot, then try the deck without screws. If it is tight, increase `lap_gap` to 0.3 mm. Pull warped corners in with the screws only gently.
- **Safety eye:** below the eye the tray steps back to its old line, which leaves room for the 6 mm elastic cord.
- **Upper two screw posts:** they now stand free of the wall, a cone at the foot stiffens them.

![Section through the overlapping edge](images/lap_joint.png)

### Cover and display

The cover sits in front of the deck, on the room side. It hides the turret, Geneva drive and lift servo. The pens stick out through a round opening, 74 mm in diameter.

- **Opening:** pull it straight off by the grip ridges. Four pairs of 6 x 3 mm magnets hold it, four pins locate it. A hinge is not possible because the pens stick out by about 60 mm.
- **Closed at the rear:** the cover is wider at the top than the housing behind it. Two shoulders on the deck now close these openings. They are part of the 4 mm plate, so they lie flat on the print bed and need neither wedges nor supports. The deck stands out 2 mm around the cover there (`cover_border` in `config.scad`).
- **Notch at the top:** two fillers on the foot of the lift tower close the gaps left and right of the safety eye, with 0.4 mm clearance at the sides and 0.3 mm at the front. The cover itself is unchanged and still pulls straight off.
- **Display:** 1.5 inch SH1107. Sellers list boards from about 34 x 45.5 to 34 x 47 mm. The board sits between two rails and slides sideways until the image is centred in the 28 x 28 mm window. Two clamps and four M2 x 6 screws then hold it. Before printing, measure the width and total thickness of your module and adjust `display_w` and `display_t` in `config.scad`.
- **Cable:** the slot in the deck is 14 x 8 mm. About 250 mm of cable lets you put the cover down next to the machine. The loop sits behind a partition on the left, which keeps it away from the turning driver. The edge of its cable opening rises at 45 degrees, so it prints without supports. The order of GND and VCC differs between modules.

![Cover closed at the rear](images/cover_shoulders.png)

## Not verified yet

- **Geneva drive:** only simulated, see above. `drive_clearance = false` in `config.scad` brings the
  old, tighter version back.
- **Balance:** see "Hidden ballast".
- **Ballast thread:** `ballast_test` before the cover.
- **Pen insert:** the light hold is estimated, one test print first.
- **Belt stop and collet:** neither the grip on the belt nor the hold on the pen has been tested. Pull
  a clamped pen with a spring scale, 5 N without slipping is enough.
- **Display module:** 34.3 mm wide and 3 mm thick is assumed. Measure yours. The machine is designed
  for an SH1107 with 128 x 128 pixels, `src/Display.cpp` still drives an SSD1306 with 128 x 32.
- **Hall signal:** calculated, not measured.
- **Setting gauge for the pen length:** wanted, not designed. The nut pushes the insert up to 1.2 mm
  towards the wall while tightening, so the gauge has to hold the pen at its tip.
