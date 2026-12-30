# CLAUDE.md - mechanic

Start here when working on the mechanic. [description.md](description.md) says what the machine is:
parts, bill of materials, assembly, wiring, design notes. This file says how to change it without
breaking it. The rules of the repository root ([../../CLAUDE.md](../../CLAUDE.md)) apply too: files,
comments and commit messages are in English, the conversation with Franz is in German.

## State

Version 1.0 of 30 December 2026. It replaces an earlier four-pen changer, now in `archive/hardware`
(local only). None of its numbers apply here. The board is `../pcb`. PLAN.md section 7 in the root
lists what the firmware still needs.

A first version has been printed. Deck, tray, tower and union nuts changed on 28 and 29 December and
have to be printed again. What nobody has tried on hardware is listed in description.md under "Not
verified yet". Do not turn a calculated value there into a fact.

## Commands

```
python build.py                 # export everything out of date to print/, check the meshes
python build.py deck --force    # one part
python build.py --list
openscad scad/assembly.scad     # the machine, F5 only
```

- `build.py` fails a part on any OpenSCAD warning. OpenSCAD exits with 0 when an include is missing
  and then exports nonsense, so do not relax that.
- A new printed part needs a line in `part_list()` in `build.py`, a line in `scad/assembly.scad`, and
  a row in "Printed parts" of description.md.
- The staleness check looks at the part's own file, `config.scad` and `build.py`. After an update of
  BOSL2 or OpenSCAD use `--force`.
- `print/` is generated and not in git. Never edit an STL there.

## Frame and conventions

- x = across, y = up, z = distance from the wall, in mm. The origin is the centre of the active pen
  on the wall. Modules draw their part in its installed position; `print_bed = true` at the end of
  the file turns it for printing. `sleeve()`, `union_nut` and `pen_insert()` have their x/y origin on
  the pen axis, `lever()` on its own axis, `axle_collar()`, `roller_cap()`, `roller_spacer()`,
  `belt_stop()` and `display_clamp()` where they rest on their neighbour.
- "Rear" is the wall side, "front" the room side, in all files. **Franz says it the other way
  round**: his "vorne" is the wall side, his "hinten" the room side. Ask when it matters.
- A dimension that affects two or more parts lives in `config.scad`, everything else at the top of
  the part's own file, with a range comment for the customizer.
- `config.scad` includes `BOSL2/rounding.scad` on top of `std.scad`. Franz's BOSL2 needs it.
- Assembly angles: driver 0 = rest, 360 = one pen further. The rest position is the middle of the
  dwell.

## Vitamins

`vitamins/` holds the bought parts, `scad/vitamins.scad` puts them into the assembly. They are
envelopes for clearance, exported from the 3D build, each in the axes it was modelled in. When a
printed part moves, the placement of the bought parts on it has to be changed by hand in
`vitamins.scad`; nothing links the two. Printed parts must never import a vitamin.

## Decisions by Franz

- **Avoid glue.** Screw, clamp or snap. Glued so far: magnets, Hall sensor, dowel pin, self-adhesive
  glides, bushings only if loose. Screws lock without glue: nylon lock nuts, nylon patch, or the
  screw cuts into plastic. No anaerobic threadlocker, it can crack ABS.
- **Countersunk screws** wherever possible, they centre the part and look better.
- ABS for everything except the pen inserts (TPU 95A). The printer is a Voron with a tool changer, so
  two-colour parts are two STLs in the same position.
- The visible side of the deck prints face down.
- Printed retaining rings instead of DIN 471, printed axle collar with an M3 set screw in a square nut.
- Ballast hidden in the cover: four M12 nuts on printed studs.
- One Hall sensor for everything, because only one analogue pin is free.
- The drum with all pens must come off to the front.
- Tray and deck share one outline with an overlapping edge.
- Both horn pockets fit the real horns (`horn_...`, `lift_...` in `config.scad`). Do not change them.

## Traps

- **Pen tips pass 1 mm above the tray floor.** Nothing below the drum may stand above it, cables
  included.
- **No cable clip right below the shaft of the lift servo cable.** It lowers the calculated reserve
  of the deck at the safety eye from 2.1 to 1.2, the target is 2.
- **Drum and driver are 0.45 mm apart**, and `horn_face` moves the driver. Beyond 0.6 mm it may touch.
- **The lift lever beyond 20 degrees hits the cover.** The service position of 70 degrees is only for
  a removed cover, and the roof of the tower has to end at 65 mm from the wall for it.
- **Slots and locking arcs** of drum and driver are shared in `config.scad`. They jammed in earlier
  versions; change them only together with a new contact simulation or test print.
- **Mass and balance.** The centre of mass has to stay in front of the belt plane (z = 36), otherwise
  the lower edge lifts off the wall. Mass near the wall makes it worse. The reserve is in doubt, see
  "Hidden ballast" in description.md.
- **Two parts can overlap without any warning.** After a change, export `intersection()` of the new
  part and each neighbour, with a positive control in the same run.

## Firmware side

The numbers for `Kinematics::Geometry` are in description.md. Not in the firmware yet: indexing and
homing of the turret, the service position of the lever (its own command, never part of homing or
drawing), and a driver for the SH1107 display.

## Where it came from

The parts were designed in an interactive 3D build and rebuilt in OpenSCAD, with volumes within 0.1 %.
**OpenSCAD is the source from version 1.0 on.** The build keeps the stress tests and an animated
assembly, and it is the place to try out bigger changes. Its sources are in `3d-build/project/`. It does
not follow changes made here: read [3D-BUILDS.md](3D-BUILDS.md) before working in it.
