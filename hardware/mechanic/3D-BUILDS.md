# Working on the mechanic in 3D Builds

"3D Builds" is the artifact type on claude.ai in which this machine was designed: Claude edits the
model, and you see it, turn it, measure it, comment on it and stress test it in the browser. This file
says how to go on with it from a fresh checkout. What the machine is, is in
[description.md](description.md); the rules for changing it are in [CLAUDE.md](CLAUDE.md).

## Two sources, and which one counts

| | `scad/` | `3d-build/project/` |
|---|---|---|
| Language | OpenSCAD with BOSL2 | Partdown, the text format of 3D Builds |
| Used for | the STLs that get printed | designing, looking, stress tests, animated assembly |
| Built by | `build.py`, on any computer | the artifact on claude.ai |
| Has only this one | test pieces, `build.py` checks | tests, "Try it", "Build it" |

**`scad/` counts.** If the two disagree, the machine is what `scad/` says. The build is the workbench:
ideas are tried there, and a change is finished only when it is in `scad/` as well. There is no
converter between the two. Claude carries a change over by hand and checks the volumes.

`3d-build/project/` is a copy of the sources of the artifact, taken on 30 December 2026. On that day
both described the same machine. The copy does not update itself, and neither does the artifact.

## Starting from a fresh checkout

You need a claude.ai account with artifacts, and Claude with the repository: a Claude Code session on
the checkout, or a claude.ai project that can reach it. In a session on your own computer Claude also
needs Node.js 22 or newer.

Then say what you want, for example:

> Read `hardware/mechanic/3D-BUILDS.md`. Continue the mechanic in 3D Builds: make the cover 5 mm
> deeper.

**A. With Franz's account.** The existing build is the place to go on:
https://claude.ai/code/artifact/d22891a9-2774-4130-815a-91a67378dd70. It is private, nobody else can
open it. You can open it without a checkout and work in its own chat, but then `scad/` and this folder
know nothing of the change until the steps below are done.

**B. With another account, or if the build is gone.** Claude creates a new, empty build from the type
"3D Builds" and publishes the files of `3d-build/project/` into it. Put its link into this file.

## One change, from idea to print

1. **Compare first.** Claude downloads the sources of the artifact and compares them with
   `3d-build/project/`. If they differ, somebody worked in the browser: finish that change (steps 4 to
   7) or drop it before starting another.
2. **Design in the build** until it looks right. Overlaps, clearances and "Try it" are checked there.
3. **Rerun the stress tests** whose parts changed.
4. **Carry it over to `scad/`**: shared dimensions into `config.scad`, the rest into the part's file.
   If a bought part moved, update `scad/vitamins.scad` too.
5. **Build and compare**: `python build.py`. The volume of every changed part has to match the build
   within about 0.1 %, and so do its outer dimensions. Tiny parts and digits differ a little more, the
   fonts are not the same.
6. **Update** `description.md`, and copy the sources from the artifact back to `3d-build/project/`.
7. **Commit** `scad/`, `3d-build/` and `description.md` together.

A small correction can go into `scad/` directly. Then make it in the build as well, or the next change
there starts from an old machine.

## Notes for Claude

- The type is `8cb0ad20-41d2-4cbc-a6e0-5db7842d7614`. Load its instructions first and follow them for
  the tools, the checksum and saving. They change with every release, so nothing of them is copied here.
- Copied here: `project/*.part.txt`, `main.asm.txt`, `*.tab.txt`, `*.test.txt`, `design.json`,
  `change.json`, `saved-views.json`, `manifest.txt`. Not copied: `*.mesh.txt` and `*.stress.txt`, which
  the tools make again.
- Axes: the build has z up and the front towards -y. `scad/` has x across, y up, z away from the wall.
  A point (x, y, z) of the build is (x, z, -y) in `scad/`.
- Most files have the same name as in `scad/`. The others:

  | Build | `scad/` |
  |---|---|
  | `axle_cap` | `axle_collar` |
  | `circlip` | `retaining_ring` |
  | `drum`, `drum_numbers` | `drum` |
  | `nut`, `nut_number` | `union_nut` |
  | `insert` | `pen_insert` |
  | `main.asm` | `assembly` |
  | `motor`, `servo`, `shaft`, `*_cable` and the like | `../vitamins`, placed in `vitamins.scad` |

- Expected messages: the pen inserts overlap the union nuts (they are squeezed), the self-tapping
  screws overlap the driver, a thin wall is reported in the cover, and the numbers are separate pieces.
- The answer of the test `lift_lever` is out of date by the tools' own account. Rerun it before
  relying on it.
- The pockets for the servo horns are measured on the real parts. Leave them alone, see CLAUDE.md.

## What has been tried

On 30 December 2026 the files of `3d-build/project/` alone, without the artifact, were built with the
tools of the type. The result was byte for byte the mesh that the artifact shows. Not tried: publishing
them into a new artifact, and working from another account.
