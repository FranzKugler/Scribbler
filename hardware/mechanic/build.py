#!/usr/bin/env python3
"""
build
Exports every printed part of the mechanic from scad/ to an STL in print/.

    python build.py                      # everything that is out of date
    python build.py deck tower           # only outputs whose name contains one of these
    python build.py --force              # everything, even if it is up to date
    python build.py --list               # what gets printed, how often, in what
    python build.py --pen 9.5 11.5       # one pen insert for each pen diameter
    python build.py --openscad "C:\\Program Files\\OpenSCAD (Nightly)\\openscad.com"

Needs Python 3.8+, OpenSCAD and BOSL2, nothing from pip. OpenSCAD is looked for in
--openscad, the environment variable OPENSCAD, the PATH and the usual install
folders, in that order. BOSL2 belongs into the OpenSCAD library folder; --bosl2
takes any other place.

A part only lands in print/ after its mesh has been checked: OpenSCAD reports a
missing include as a mere warning and still exits with 0, so every warning counts
as a failure here, and the mesh has to be closed. When a part fails, its old STL is
removed as well - better no file than one that no longer matches the source.

Two-colour parts come out as two STLs in the same position (..._body and
..._numbers). Load both into the slicer as one object with two bodies.

What it is not: a slicer, and not the place for dimensions. Those live in scad/.
The table PARTS below is the only list of what belongs to the machine; a new part
needs a line here.
"""

import argparse
import concurrent.futures
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import time
from collections import namedtuple
from pathlib import Path

HERE = Path(__file__).resolve().parent
SCAD = HERE / "scad"
PRINT = HERE / "print"

Part = namedtuple("Part", "out source defines quantity material")

GREY = "ABS light grey"
ORANGE = "ABS orange"
BLACK = "ABS black"
RED = "ABS red"


def part_list(pen_diameters):
    parts = [
        Part("tray", "tray", {}, 1, GREY),
        Part("deck", "deck", {}, 1, GREY),
        Part("cover", "cover", {}, 1, GREY),
        Part("tower", "tower", {}, 1, GREY),
        Part("driver", "driver", {}, 1, GREY),
        Part("sleeve", "sleeve", {}, 6, GREY),
        Part("axle_collar", "axle_collar", {}, 1, GREY),
        Part("roller_spacer", "roller_spacer", {}, 2, GREY),
        Part("roller_cap", "roller_cap", {}, 2, GREY),
        Part("lever", "lever", {}, 1, ORANGE),
        Part("belt_stop", "belt_stop", {}, 2, ORANGE),
        Part("retaining_ring", "retaining_ring", {}, 6, ORANGE),
        Part("display_clamp", "display_clamp", {}, 2, ORANGE),
        Part("drum_body", "drum", {"colour_part": "drum"}, 1, BLACK),
        Part("drum_numbers", "drum", {"colour_part": "numbers"}, 1, RED),
    ]
    for n in range(1, 7):
        parts.append(Part("union_nut_%d_body" % n, "union_nut",
                          {"number": n, "colour_part": "nut"}, 1, BLACK))
        parts.append(Part("union_nut_%d_numbers" % n, "union_nut",
                          {"number": n, "colour_part": "numbers"}, 1, RED))
    for d in pen_diameters:
        parts.append(Part("pen_insert_" + ("%.1f" % d).replace(".", "_"), "pen_insert",
                          {"pen_d": d}, "1 per pen", "TPU 95A"))
    for name in ("horn_test", "horn_test_lift", "ballast_test"):
        parts.append(Part("test_pieces/" + name, name, {}, 1, "ABS, test piece"))
    return parts


# ------ finding the tools ------

def openscad_candidates():
    if os.environ.get("OPENSCAD"):
        yield os.environ["OPENSCAD"]
    # openscad.com is the console program on Windows. openscad.exe is a window
    # program and does not reliably hand its messages back.
    for name in ("openscad.com", "openscad", "openscad-nightly"):
        found = shutil.which(name)
        if found:
            yield found
    for variable in ("ProgramFiles", "ProgramFiles(x86)", "LOCALAPPDATA"):
        base = os.environ.get(variable)
        if base:
            for sub in ("", "Programs"):
                # the nightly comes first, it is many times faster
                for folder in ("OpenSCAD (Nightly)", "OpenSCAD Nightly", "OpenSCAD"):
                    yield str(Path(base) / sub / folder / "openscad.com")
    yield "/Applications/OpenSCAD.app/Contents/MacOS/OpenSCAD"


def find_openscad(wanted):
    if wanted:
        path = shutil.which(wanted) or wanted
        if not Path(path).is_file():
            sys.exit("OpenSCAD not found at " + wanted)
        return path
    for path in openscad_candidates():
        if Path(path).is_file():
            return path
    sys.exit("OpenSCAD not found. Install it from https://openscad.org or give its path\n"
             "with --openscad or in the environment variable OPENSCAD.")


def run(command, env):
    done = subprocess.run(command, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    return done.returncode, done.stdout.decode("utf-8", "replace")


def complaints(log):
    return [line for line in log.splitlines()
            if re.match(r"\s*(WARNING|ERROR|TRACE|Can't)", line)]


def check_tools(openscad, env):
    """Version and speed-up flags of OpenSCAD. Ends the script if BOSL2 is missing."""
    _, text = run([openscad, "--version"], env)
    match = re.search(r"(\d{4})\.(\d+)", text)
    if not match:
        sys.exit("%s does not answer like OpenSCAD: %s" % (openscad, text.strip()))
    _, usage = run([openscad, "--help"], env)
    fast = ["--backend=manifold"] if "--backend" in usage else []

    with tempfile.TemporaryDirectory() as folder:
        probe = Path(folder) / "probe.scad"
        probe.write_text("include <BOSL2/std.scad>\ninclude <BOSL2/rounding.scad>\n"
                         "include <BOSL2/threading.scad>\ncuboid(1);\n")
        code, log = run([openscad, "-o", str(Path(folder) / "probe.stl"), str(probe)], env)
    if code or complaints(log):
        sys.exit("BOSL2 does not load:\n  " + "\n  ".join(complaints(log) or [log.strip()]) +
                 "\nPut https://github.com/BelfrySCAD/BOSL2 as a folder named BOSL2 into the\n"
                 "OpenSCAD library folder (File > Show Library Folder), or use --bosl2.")
    return match.group(0), fast


# ------ the mesh ------

def read_stl(path):
    """Triangles of a binary or ASCII STL, corners as tuples of floats."""
    data = path.read_bytes()
    if len(data) >= 84 and len(data) == 84 + 50 * struct.unpack_from("<I", data, 80)[0]:
        return [(v[3:6], v[6:9], v[9:12]) for v in struct.iter_unpack("<12fH", data[84:])]
    corners = [struct.unpack("<3f", struct.pack("<3f", *map(float, m)))
               for m in re.findall(r"vertex\s+(\S+)\s+(\S+)\s+(\S+)", data.decode("ascii", "replace"))]
    return list(zip(corners[0::3], corners[1::3], corners[2::3]))


def inspect(triangles):
    """(size, volume in cm3, number of open edges)"""
    if not triangles:
        return (0, 0, 0), 0.0, 0
    edges = {}
    volume = 0.0
    for a, b, c in triangles:
        volume += (a[0] * (b[1] * c[2] - b[2] * c[1]) + a[1] * (b[2] * c[0] - b[0] * c[2])
                   + a[2] * (b[0] * c[1] - b[1] * c[0]))
        if a == b or b == c or a == c:
            continue        # collapsed by rounding, has no area
        for start, end in ((a, b), (b, c), (c, a)):
            if start < end:
                edges[start, end] = edges.get((start, end), 0) + 1
            else:
                edges[end, start] = edges.get((end, start), 0) - 1
    points = [p for t in triangles for p in t]
    size = tuple(max(p[i] for p in points) - min(p[i] for p in points) for i in range(3))
    return size, volume / 6000.0, sum(1 for n in edges.values() if n)


def write_stl(path, triangles):
    with open(path, "wb") as f:
        f.write(b"Scribbler mechanic".ljust(80, b" "))
        f.write(struct.pack("<I", len(triangles)))
        for a, b, c in triangles:
            u = [b[i] - a[i] for i in range(3)]
            v = [c[i] - a[i] for i in range(3)]
            n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
            length = sum(x * x for x in n) ** 0.5 or 1.0
            f.write(struct.pack("<12fH", *(x / length for x in n), *a, *b, *c, 0))


# ------ building ------

def scad_value(value):
    return '"%s"' % value if isinstance(value, str) else repr(value)


def up_to_date(part):
    target = PRINT / (part.out + ".stl")
    if not target.exists():
        return False
    # BOSL2 and OpenSCAD itself are not looked at: use --force after an update
    sources = (SCAD / (part.source + ".scad"), SCAD / "config.scad", Path(__file__))
    return target.stat().st_mtime >= max(s.stat().st_mtime for s in sources)


def build(part, openscad, fast, env):
    """(part, error or None, one line about the result)"""
    started = time.time()
    target = PRINT / (part.out + ".stl")
    target.parent.mkdir(parents=True, exist_ok=True)
    if target.exists():
        target.unlink()

    command = [openscad] + fast
    for name, value in part.defines.items():
        command += ["-D", "%s=%s" % (name, scad_value(value))]
    with tempfile.TemporaryDirectory() as folder:
        raw = Path(folder) / "part.stl"
        code, log = run(command + ["-o", str(raw), str(SCAD / (part.source + ".scad"))], env)
        trouble = complaints(log)
        if code or trouble or not raw.exists():
            return part, "\n".join(trouble[:8]) or log.strip()[-600:] or "no output", ""
        triangles = read_stl(raw)

    size, volume, open_edges = inspect(triangles)
    if not triangles or volume <= 0:
        return part, "the mesh is empty", ""
    if open_edges:
        return part, "the mesh is not closed, %d open edges" % open_edges, ""
    write_stl(target, triangles)
    return part, None, "%6.1f x %6.1f x %5.1f mm  %7.2f cm3  %4.0f s" % (
        size + (volume, time.time() - started))


def main():
    parser = argparse.ArgumentParser(description="Export all printed parts to print/.")
    parser.add_argument("names", nargs="*", help="only outputs whose name contains one of these")
    parser.add_argument("--force", action="store_true", help="also build what is up to date")
    parser.add_argument("--list", action="store_true", help="show the parts and build nothing")
    parser.add_argument("--pen", nargs="+", type=float, default=[9.5], metavar="MM",
                        help="pen diameters to make inserts for, 8 to 12 (default 9.5)")
    parser.add_argument("--jobs", type=int, default=max(1, min(4, (os.cpu_count() or 2) // 2)),
                        help="parts to build at the same time (default %(default)s)")
    parser.add_argument("--openscad", help="path of the OpenSCAD program")
    parser.add_argument("--bosl2", help="folder that contains BOSL2, if it is not in the library folder")
    args = parser.parse_args()
    if any(not 8 <= d <= 12 for d in args.pen):
        parser.error("--pen: the insert is made for pens from 8 to 12 mm")

    parts = [p for p in part_list(args.pen)
             if not args.names or any(n.lower() in p.out for n in args.names)]
    if not parts:
        parser.error("no part has a name like that, see --list")
    if args.list:
        for p in parts:
            print("%-28s %-10s %s" % (p.out, p.quantity, p.material))
        return 0

    todo = [p for p in parts if args.force or not up_to_date(p)]
    if len(todo) < len(parts):
        print("%d of %d parts are up to date" % (len(parts) - len(todo), len(parts)))
    if not todo:
        return 0

    openscad = find_openscad(args.openscad)
    env = dict(os.environ)
    if args.bosl2:
        env["OPENSCADPATH"] = str(Path(args.bosl2).resolve())
    version, fast = check_tools(openscad, env)
    print("OpenSCAD %s%s, %d parts, %d at a time" % (
        version, " with Manifold" if fast else "", len(todo), args.jobs))
    if not fast:
        print("This version takes some minutes. A current development snapshot from\n"
              "openscad.org needs seconds.")

    failed = 0
    with concurrent.futures.ThreadPoolExecutor(max(1, args.jobs)) as pool:
        jobs = [pool.submit(build, p, openscad, fast, env) for p in todo]
        for job in concurrent.futures.as_completed(jobs):
            part, error, line = job.result()
            if error:
                failed += 1
                print("FAILED %s\n    %s" % (part.out, error.replace("\n", "\n    ")), flush=True)
            else:
                print("ok     %-28s %s" % (part.out, line), flush=True)
    print("%d built, %d failed, in %s" % (len(todo) - failed, failed, PRINT))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
