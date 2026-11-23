/**
 * vitamins
 * The bought parts, as collision bodies.
 *
 * Each module draws a primitive built from the real part's measured envelope,
 * and imports the vendor mesh from ../stl/ instead when that part is listed in
 * VIT_STL. The primitive is the default on purpose: it is never smaller than
 * the real part, it carries the dimensions where they can be read, and it
 * renders in no time. The vendor meshes are for looking at.
 *
 * Datum of every module is stated in its comment. A vendor mesh almost never
 * arrives on it, so VIT_FIX below rotates and shifts each one into place; the
 * values there were measured with scripts/step2stl.py, which prints the
 * bounding box of what it writes.
 *
 * Converting a vendor STEP:
 *   "C:\\Program Files\\FreeCAD 1.0\\bin\\freecadcmd.exe" scripts/step2stl.py -- \\
 *       hardware/stl/<part>.STEP hardware/stl/<part>.stl [deflection]
 *
 * What it is not: a model of the bought parts. No fasteners, no leads, no
 * horn - a clearance check needs an envelope, not a likeness.
 *
 * @author   Franz Kugler / franz _AT_ franz _MINUS_ kugler _DOT_ de
 * @version  1.1
 * @created  22.11.2026
 * @updated  22.11.2026
 */

include <scribbler_config.scad>

STL_DIR = "../stl/";

// Parts to draw from the vendor mesh instead of the primitive, e.g.
// ["fs90r", "mg90s"]. The NEMA 17 mesh is 85k facets and makes the preview
// crawl, so it stays off unless a picture is wanted.
VIT_STL = [];

// [name, file, translate, rotate] - rotate first, then translate, which is
// what brings the vendor mesh onto the datum described at each module.
VIT_FIX = [
    // output axis on +Y at (0, *, -5.45), top face at Y = 30, body towards -Y
    ["fs90r",   "servo_fs90r.stl",   [5.45, 30.00, 0], [180, -90, 0]],
    // the same model family, 1,2 mm taller
    ["mg90s",   "servo_mg90s.stl",   [5.25, 31.20, 0], [180, -90, 0]],
    // shaft on +Z, body towards -Z, mounting face at Z = +0.40
    ["nema17",  "nema17_17hs08.stl",  [0, 0.40, 0],    [90, 0, 0]],
    // bore on +Z, hub at Z = 0..7, teeth 8..20, upper flange 20..22; the hub
    // ends up towards the wall, the thin flange against the motor
    ["pulley",  "gt2_pulley_16t_b5.stl", [0, -14, 0],  [-90, 0, 0]],
    // bore on +Z, centred on the origin, 4,0 thick
    ["bearing", "bearing_623zz.stl",  [0, 2, 0],       [-90, 0, 0]],
];

function vit_fix(name) =
    let(r = [for (f = VIT_FIX) if (f[0] == name) f])
    len(r) ? r[0] : [name, str(name, ".stl"), [0, 0, 0], [0, 0, 0]];

function vit_use(name) = len([for (h = VIT_STL) if (h == name) h]) > 0;

module vit(name) {
    if (vit_use(name)) {
        f = vit_fix(name);
        translate(f[2]) rotate(f[3]) import(str(STL_DIR, f[1]));
    } else {
        children();
    }
}

// --------------------------------------------------------------------------
// NEMA 17 pancake. Datum: shaft axis on +y, origin at the mounting face,
// shaft towards -y, body towards +y.
//
// Measured from hardware/stl/nema17_17HS08-1004S.step: body 42,29 square and
// 22,15 long, boss 22,0 x 1,6, shaft 5,0 x 19,6. The cable leaves the body on
// one side - in this datum towards -z, which is where the vendor model puts
// it; turn the module about y if the real build routes it elsewhere.
module nema17(len = MOTOR_LEN, boss_d = 22.0, boss_h = 1.6, shaft = 19.6) {
    vit("nema17") {
        translate([-MOTOR_BODY / 2, 0, -MOTOR_BODY / 2])
            cube([MOTOR_BODY, len, MOTOR_BODY]);
        rotate([90, 0, 0]) {
            cylinder(d = boss_d, h = boss_h, $fn = 48);
            cylinder(d = MOTOR_SHAFT_D, h = shaft, $fn = 24);
        }
    }
}

// GT2 16T pulley with flanges. Datum: bore axis on +y, origin at the BELT
// PLANE - the middle of the toothed section - with the hub towards -y, where
// its grub screws can be reached from the front, and the thin upper flange
// towards the motor, which is what keeps the part out of the motor's face.
// The belt plane is the datum because
// that is the quantity the firmware knows (midPulleyToWall), and the carrier
// is what gets drawn around it.
module gt2_pulley_16t() {
    vit("pulley") rotate([-90, 0, 0]) {
        translate([0, 0, -PULLEY_FRONT])
            cylinder(d = PULLEY_HUB_D, h = PULLEY_HUB_L + 1, $fn = 48);
        translate([0, 0, -PULLEY_TOOTH_W / 2])
            cylinder(d = PULLEY_TOOTH_D, h = PULLEY_TOOTH_W, $fn = 32);
        translate([0, 0, PULLEY_TOOTH_W / 2])
            cylinder(d = 13.7, h = PULLEY_BACK - PULLEY_TOOTH_W / 2, $fn = 40);
    }
}

// 623ZZ, 3 x 10 x 4. Datum: bore axis on +y, origin at the front face.
module bearing_623zz() {
    vit("bearing")
        rotate([-90, 0, 0]) cylinder(d = 10, h = 4, $fn = 36);
}

// Feetech FS90R, continuous rotation. Datum: output axis on +y, origin at the
// face the horn sits on, body towards +y, +x along the body away from the
// output shaft's own end.
//
// Measured: 32,25 over the mounting tabs, 12,30 thick, 30,00 from the tab
// plane to the horn face, output axis 5,45 off the body's centre.
module servo_fs90r() {
    vit("fs90r") {
        translate([FS90R_SHAFT_X - FS90R[0] / 2, 0, -FS90R[1] / 2])
            cube([FS90R[0], FS90R[2], FS90R[1]]);
        rotate([-90, 0, 0]) cylinder(d = 5, h = 4, $fn = 20);
    }
}

// Tower Pro MG90S. Same datum. Measured: 32,50 x 12,50 x 31,20, axis 5,25 off.
module servo_mg90s() {
    vit("mg90s") {
        translate([MG90S_SHAFT_X - MG90S[0] / 2, 0, -MG90S[1] / 2])
            cube([MG90S[0], MG90S[2], MG90S[1]]);
        rotate([-90, 0, 0]) cylinder(d = 5, h = 4, $fn = 20);
    }
}

// SS49E in TO-92, or a DRV5053 on a small carrier. Datum: sensing face at the
// origin, facing -y, leads towards +y.
module hall_ss49e() {
    translate([-2.5, 0, -2]) cube([5, 4, 4]);
}

// A pen. Datum: tip at the origin, shaft along +y.
module pen(length = PEN_LEN_SHORT, d = PEN_D) {
    rotate([-90, 0, 0]) cylinder(d = d, h = length, $fn = 32);
}

// A pen's clamped collar, behind the rear plate: the return spring's seat,
// what the plunger pushes, and what comes out with the pen.
module pen_collar(od = COLLAR_OD, w = 7) {
    rotate([-90, 0, 0]) difference() {
        cylinder(d = od, h = w, $fn = 40);
        translate([0, 0, -1]) cylinder(d = PEN_D, h = w + 2, $fn = 32);
    }
}
