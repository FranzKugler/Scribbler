# hardware/scad — the pen changer's geometry

A collision model of the four-pen magazine, written in OpenSCAD. Its job is not to look like the
bot: it is to say, in numbers, whether the parts can share the space. Every run prints a pass /
fail line per clearance.

```
openscad -o out.png hardware/scad/scribbler_geometry.scad
```

The picture is a by-product; the report goes to stderr. Nothing else is needed to use this — the
vendor meshes in `../stl` are optional (see *Vitamins* below).

## The frame

Origin is the **midpoint of the two pulley axes, projected onto the wall**.

| | |
|---|---|
| +x | to the right, along the line between the pulley axes |
| +y | away from the wall, into the room; the wall is the plane y = 0 |
| +z | up |

So the pulley axes are at (±44,75, 41, 0) and the working pen at (0, \*, −40). With
`PEN_DROP = 0` the pen is the origin, which is the only case `Kinematics` describes today — see
PLAN.md §7.1.

Station angles are measured from +z towards +x, so station 0 is straight up from the magazine's
axis and station 2 straight down. Both `station_xz()` and the hall's finger use that convention;
if you add something angular, use it too.

### The one trap in that frame

A plate drawn as a 2D profile with the bot's **z as its own y**, extruded towards the room, has
the frame (bot x, bot z, bot y). Swapping two axes is a reflection, so **no rotation maps it onto
the bot** — and `rotate([-90, 0, 0])`, which looks like the obvious placement, silently turns it
upside down.

Every such part therefore carries **one `mirror([0, 1, 0])` around its body**, and is then placed
with the same `rotate([-90, 0, 0])` as everything else. The mirror lives inside the part, so the
exported STL is still the part you print. `chassis_part()`, `core_bracket()` and
`magazine_part()` do it; `scribbler_config.scad` has the note, and `station_part_angle()` is the
angle to turn a feature by **inside** such a part, because `rotate([0,0,a])` turns +y towards −x
while the stations run from +z towards +x.

On a four-fold part like the magazine that last one is invisible — every bore still lines up, and
only *which* bore is station 0 changes, which is exactly what the hall has to recognise.

## The files

| | |
|---|---|
| `scribbler_config.scad` | every number, with where it came from: `[K]` the firmware, `[S]` measured from Mural's STEP or a vendor model, `[D]` a decision with its reason. Also the checks. |
| `scribbler_geometry.scad` | the collision scene, and the one that prints the report. `$t` turns the crank and the magazine follows through the real Geneva motion. |
| `assembly.scad` | the same bot drawn as parts instead of keep-outs, each in its own colour. `-D EXPLODE=30` pulls the groups apart. |
| `vitamins.scad` | bought parts, as envelopes or as vendor meshes |
| `geneva.scad` | the index drive, parametric in the slot count |
| `magazine.scad` | the printed drum |
| `core.scad` | the bracket on the mast, the wheel on the hub, the crank on the servo |
| `shell.scad` | the chassis: one plate at the front that everything hangs off |
| `plunger.scad` | the rail and carrier that press the working pen on the wall |
| `mounts.scad` | the pen collar and the roller bracket |

Printing one part:

```
# PowerShell
openscad -o magazine.stl --export-format binstl -D PART=\"magazine\" hardware/scad/magazine.scad
# Git Bash
openscad -o magazine.stl --export-format binstl -D PART='"magazine"' hardware/scad/magazine.scad
```

`magazine.scad` also has `PART="gauge"`: one sleeve at three bores, nominal and ±0,15. Print that
before the drum and set `SLEEVE_BORE` from whichever takes a guide ring without rattling.

`geneva.scad` has `PART="wheel"` and `PART="crank"`. Print that pair before anything else is
built and turn it by hand. At R = 11 the flank clearances are about 0,25 mm; if a printer cannot
hold that, the same envelope takes a pawl on a four-tooth star instead, which engages at r ≈ 22
and stays further from the pen shafts.

Twelve things export: `chassis`, `magazine` and its `gauge`, `wheel` and `crank` (geneva.scad,
the test pair — the working wheel is part of the drum), `bracket`, `collar`, `roller`, `rail`,
`carrier`, and `ring` / `rings` — those last two are turned in POM, not printed, and `rings`
gives three at ±0,15 to try in the drum's own bore once it is printed.

The drum and the collar are a **pair**: the drum carries two bayonet lugs per station and the
collar the two notches that pass them (§7.11). Print one of each and try the quarter turn before
printing the drum for real.

## Looking at it

```
openscad hardware/scad/assembly.scad
openscad -o asm.png --imgsize=1400,1400 -D EXPLODE=30 hardware/scad/assembly.scad
```

`assembly.scad` draws the printed parts rather than the keep-out bodies, one colour each, with
the bought parts in a common grey and the four pens in the four colours the changer exists for.
`STATE="free"` pulls the plunger back. It owns the colours and the explode and nothing else:
every placement in it comes from the module that owns the part, so the picture cannot drift away
from the model. It prints the clearance report too, so a picture can never quietly be of a layout
that no longer passes — but `scribbler_geometry.scad` is still the file that decides, because it
is the one drawing the bodies the checks are written against.

It earned that on its first day. Two parts were placed upside down — the chassis had its magazine
lobe above the motors and the working pen's hole 40 mm *above* the axes, the core bracket reached
up from the magazine axis while its crank hangs below it — and **not one of the 43 clearances saw
it**, because a clearance is a number computed from constants and the bug was in a transform. A
picture is the only check that covers that class, which is the reason this file prints the report
rather than the other way round.

Then it found more, and those were not transforms but missing checks: the return springs' ⌀22
seats stood 3,3 mm through the rollers' own track; the two lower wall pads were 6,3 mm off the
end of the plate, standing on air; and the roller brackets' feet were 0,2 mm from the circle the
pen shafts sweep. All of them are rows in `CHECKS` now, which is the rule — every clearance is a
check, and a part that has a new neighbour has a new row.

A fourth was caught by exporting rather than by looking: the guide rings were first drawn at
⌀10,3 over a ⌀10 pen, a 0,15 mm wall that their own chamfers removed entirely, and the STL came
out 5,1 mm tall instead of 6. `Ringwand traegt` is that lesson.

## The two keep-outs everything is built around

**The pen shafts sweep a ring.** Every station passes every angle, and a pen is solid from its tip
to its tail, so the ring r = 31…42 round the magazine axis is forbidden to anything fixed over the
whole depth. That leaves outside the ring, or inside the core it encloses. The index drive went
into the core, which costs no depth because the pens have already paid for it.

The ring is the pens *with their adapters*: two ⌀12 guide rings each, which is what actually
slides in the sleeve, so it is 30,5…42,5 and not 31…42. The machine never touches a pen; it
touches an adapter set that varies with the pen and never with the machine.

The way out, for anything that has to *touch* a pen, is the collar: it is ⌀24 on a ⌀10 pen, so
its rear face reaches r 48,5 and the band **r 43…48,5 is collar that is never shaft, at any
depth**. That 5,5 mm band is where the plunger's pad pushes, and it is the reason the plunger can
be axial — it never enters the ring, and it clears the way by pulling straight back behind the
collars rather than swinging out sideways.

**The belts run up and outwards from the pulleys.** Above the pulley axes nothing may cross
x = ±44,75 while it is anywhere near the belt plane. Behind the belt plane (y > 41) and well in
front of it the limit does not apply, which is what lets the roller brackets sit at radius 54 —
and what lets the chassis be 132 mm wide at y = 2…5, where no belt ever is.

**And the board hangs below all of it, 28 mm in front of the belts.** That clearance in y is what
frees its outline in x and z: it is a 132 × 108 plate with a ⌀93 hole for the carousel, and its
straight top edge at z = −32,5 passes under both the motor bodies (z −21) and the plunger rail
(r 50), so it needs no notch for either and may run straight out to x = ±66. Its USB-C socket is
at the bottom on x = 0, facing down — that is not styling, it is what keeps the power cable off
the carousel, and PLAN.md §7.9 is the whole argument. 132 is the chassis's own width, so the
board is flush with the plate and sets nothing.

**And the 47 mm between the motor bodies.** Anything at |x| < 23,6 may pass through the motors'
depth, y 50…72. The plunger's rail lives there, and so does its servo — just behind the motors,
3,1 mm clear of the right one's rear tabs.

## How many pens

Four, and `PEN_COUNT` is the only place that says so. It was not always: until 2026-11-23 the
number four sat in the model four more times, as the coincidence `tan 45° = 1`, in the Geneva's
centre distance (`GEN_R·√2`) and crank radius (`GEN_R`), in the slot's inner end (`a − R` rather
than `a − r`), and in the check that keeps neighbouring collars apart (`CAR_R·√2`). None of them
drew a wrong part — at four stations all four are right. What they did was make the model unable
to answer a question about itself: turn `PEN_COUNT` up and exactly one row failed, and it was
the broken formula, not the real limit.

They are formulas now, and two checks were added that nothing had ever needed
(`Federsitze frei voneinander`, `Arme getrennt an der Nabe`), so the question can be asked:

```
openscad -o x.csg -D STRICT=false -D PEN_COUNT=6 scribbler_geometry.scad
```

Six is clean. Seven fails on the arms, nine on the collars — **eight is the limit**, and it is
the ⌀24 collars, which at nine stations are 0,03 mm short of their margin. PLAN.md §7.3 has the
table and the reason the index drive gets *easier* with more slots rather than harder; §7.7 has
what the extra mass does.

The slot count is committed when the drum is printed, because the Geneva wheel is part of it.

## Mass

It is worth re-running when a part changes, because the magazine hangs 76,5 mm below the pulley
axes and `axesToCenterOfMass` is paid for there. Export the parts, then take the printed volumes
out of the STLs — ABS at 35 % infill is an effective 0,47 g/cm³ once walls and solid layers are
counted:

```python
import trimesh
m = trimesh.load("chassis.stl", force="mesh")
print(abs(m.volume) / 1000 * 1.04 * 0.45, "g")     # ABS, 35 % infill
```

and put each part at its own height: the STL's own y is the bot's z for the chassis, the
magazine and its satellites sit at CAR_Z = −76,5, and the plunger's parts at
CAR_Z + PLU_R + their local z.

As drawn the bot is **573 g with the centre of mass 27,7 mm below the axes** — 4 % heavier than
Mural and hanging considerably more stably, because this chassis is lighter than Mural's two
shells by about what the magazine, its pens and the plunger weigh together, and because the
board hangs below the carousel rather than above the motors. Printed parts are 65 g of it. The
full budget is in PLAN.md §7.7, including the two things that matter most: the centre of mass
moves 8,0 mm between an empty magazine and a full one, and the board's own height in the table
is the outline's centroid, not a weighed part.

## Reading the report

```
  Kraefte: Zugfeder 4.2 N zeichnend / 7.9 N frei, Servo 51.35 N*mm (29 % MG90S)
  Kraefte: Pad 4.09 N, Rueckholfeder 1.57 N, auf dem Papier 2.05 N (Ziel 2)
  OK    Stiftkreis frei an den Motoren vorbei: 18.19 mm (gefordert 1)
  FAIL  Kurbel bleibt im Kern: -0.06 mm (gefordert 1)
  OFFEN USB-Kabel frei vom Karussell: -51 mm (gefordert 2)
```

The force lines are not clearances and are never asserted. They are the chain from the plunger's
springs to what is left on the paper, and under them the one number that says whether any of it
is possible at all: what the belts press the whole bot against the wall with. They are printed
because every term in them is a guess away from being wrong — PLAN.md §7.4 and §7.12.

A check row may carry a unit as its fifth field. It defaults to mm, and a row that is not a
length has to say so, or the report lies about what it printed.

The number is the clearance; `gefordert` is what that clearance has to be. `STRICT = true` turns
a FAIL into an assert, which stops the render — set it false to look at a failing layout instead
of only reading about it.

`OFFEN` is a clearance whose part has not been designed yet. It is reported and never asserted,
so an unfinished corner cannot quietly pass as solved and cannot stop the rest rendering either.
Mark one by adding `true` as the fourth field of its row in `CHECKS`, and say in the comment what
is undecided. **One of the 131 rows is open today**, `Stiftkraft unter der Wandanpressung`: the
plunger is drawn pressing the pen on the paper with 2,21 N, and the belts hold the whole bot
against the wall with between 0,15 and 0,77 N depending on how far it hangs. Three pads and the
pen share that one force, so the pen cannot have more than it — PLAN.md §7.12. Three others were
open and all closed on 2026-11-23: the power cable, by moving the board down around the carousel
with its socket at the bottom on x = 0 (§7.9); the belt's slack run, by leading it outboard on a
chute instead of letting it fall where it leaves the pulley (§7.10); and the pens' back stop, by
two bayonet lugs per station on the drum (§7.11).

Ten rows came in on 2026-11-24 for the mast's foot and the index servo's lead, after the
assembly view was asked two questions it could not answer: how the steel tube is held, and where
the lead goes. It was held by 2,5 mm of round bore - which transmits no torque at all - and the
lead ran into 1 mm of blind plate. The foot is a notch in the socket now and the lead a channel
in the plate's back face, and they are the same feature. PLAN.md §7.16.

Two worth knowing, because they are the ones that fail first:

- *Stiftkreis frei an den Motoren vorbei* samples the whole swept circle, not the four stations.
  The stations clear the motors comfortably at pitch radii that the path between them does not.
- *Kurbel bleibt im Kern* is what sizes the Geneva: `GEN_A + GEN_CRANK + pin/2 + rim` against
  `CAR_R − PEN_OR`. It has 1,4 mm in hand, and it is the reason `GEN_R` is 11 and not 12.

To see a layout fail on purpose:

```
openscad -o out.png -D PEN_DROP=0 -D CAR_R=35 -D STRICT=false hardware/scad/scribbler_geometry.scad
```

## Vitamins

Bought parts draw as primitives by default, built from envelopes measured off the vendor models,
so the model is correct and fast without any mesh present. To see the real thing:

```
openscad -D VIT_STL=[\"fs90r\",\"mg90s\",\"pulley\",\"bearing\",\"nema17\"] ... 
```

`nema17` is off by default: 85 000 facets, and the count comes from the model's 176 solids, not
from the tessellation, so no deflection makes it smaller.

A vendor STEP becomes a mesh with `scripts/step2stl.py`, which runs inside FreeCAD and prints the
bounding box of what it wrote. That box is how the entry in `VIT_FIX` is worked out: each vitamin's
module says what datum it wants, and `VIT_FIX` rotates and shifts the mesh onto it.

```
"C:\Program Files\FreeCAD 1.0\bin\freecadcmd.exe" scripts/step2stl.py -- \
    hardware/stl/servo_fs90r.STEP hardware/stl/servo_fs90r.stl [deflection]
```

The report is the first six lines; everything after is FreeCAD's own banner and one line per
percent, which comes from C++ and cannot be silenced from the script.

## What this model is not

It has no wiring, and the fasteners in it are holes rather than parts. What it does carry is
drawn to the clearances, not to a fit — bores are nominal, the servo pockets follow the datasheet
outline rather than a measured part, and the springs are specified by rate and not by article
number (PLAN.md §7.4 says where to buy them and why neither is a stock size you can guess).
Print the fit gauge first, and check the pen force with a scale before believing the 2,05 N.
