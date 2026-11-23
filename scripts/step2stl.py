"""
step2stl
Tessellates a STEP file into an STL that OpenSCAD can import, and prints the
result's bounding box so the vitamin's fix-up transform can be written.

Vendors ship STEP; OpenSCAD reads STL and nothing else. This runs inside
FreeCAD, which is the only thing on this machine that speaks both.

    "C:\\Program Files\\FreeCAD 1.0\\bin\\freecadcmd.exe" scripts/step2stl.py -- \\
        hardware/stl/servo_fs90r.STEP hardware/stl/servo_fs90r.stl [deflection]

Deflection is the chord tolerance in millimetres, 0.2 by default. These meshes
are collision bodies, not parts - coarse is fine and keeps the file small. A
model built from many small solids hardly shrinks with it: the NEMA 17 stays
at 85k facets at any deflection, because the count comes from its 176 shapes.

The report is the first six lines of the output. Everything after it is
FreeCAD's own: the banner, and one line per percent from the tessellator.
Those come from C++ at a file descriptor this script cannot take away, so
pipe the output through `head -6` if it is in the way.

What it is not: a converter for the other direction, and not a repair tool. A
STEP whose solids FreeCAD cannot read comes out empty, and the script says so
instead of writing a file.
"""

import os
import sys

import FreeCAD  # noqa: F401  (provided by freecadcmd)
import Import
import Mesh
import MeshPart
import Part


def argv_after_dashdash():
    args = sys.argv[1:]
    return args[args.index("--") + 1:] if "--" in args else args


def convert(step_path, stl_path, deflection):
    doc = FreeCAD.newDocument("step2stl")
    Import.insert(step_path, doc.Name)
    doc.recompute()

    shapes = [o.Shape for o in doc.Objects
              if getattr(o, "Shape", None) is not None and not o.Shape.isNull()]
    if not shapes:
        raise SystemExit("no solid in {}".format(step_path))

    compound = Part.makeCompound(shapes)
    mesh = MeshPart.meshFromShape(Shape=compound,
                                  LinearDeflection=deflection,
                                  AngularDeflection=0.5,
                                  Relative=False)
    mesh.write(stl_path)

    bb = mesh.BoundBox
    print("{}\n  shapes {}  facets {}  -> {} ({:.0f} kB)".format(
        os.path.basename(step_path), len(shapes), mesh.CountFacets,
        os.path.basename(stl_path), os.path.getsize(stl_path) / 1024.0))
    print("  X [{:8.2f} {:8.2f}]  dx {:7.2f}".format(bb.XMin, bb.XMax, bb.XLength))
    print("  Y [{:8.2f} {:8.2f}]  dy {:7.2f}".format(bb.YMin, bb.YMax, bb.YLength))
    print("  Z [{:8.2f} {:8.2f}]  dz {:7.2f}".format(bb.ZMin, bb.ZMax, bb.ZLength))
    FreeCAD.closeDocument(doc.Name)


def main():
    args = argv_after_dashdash()
    if len(args) < 2:
        raise SystemExit("usage: step2stl.py -- <in.step> <out.stl> [deflection]")
    convert(args[0], args[1], float(args[2]) if len(args) > 2 else 0.2)


main()
