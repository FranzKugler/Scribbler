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
 * @version  1.2
 * @created  22.11.2026
 * @updated  23.11.2026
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

/** A pen at station i, in the bot's frame. Only station 0 is pressed to the
 *  wall; the other three stand PEN_LIFT back, held there by their springs.
 *  `d` is there so the keep-out model can draw the same shaft with its
 *  clearance added and still place it from one expression. */
module pen_at(i, rot = 0, length = PEN_LEN_SHORT, d = PEN_D) {
    p = station_xz(i, rot);
    translate([p[0], i == 0 ? 0 : PEN_LIFT, p[1]]) pen(length, d);
}

// A plain bearing for the mast, 6 x 10 x 8. Datum: bore on +y, origin at the
// end nearer the wall; `flange` adds the collar in FRONT of that, which is
// how the front one is fitted.
module mast_bushing(len = MAST_BUSH_L) {
    rotate([-90, 0, 0]) difference() {
        union() {
            cylinder(d = MAST_BUSH_FL_D, h = MAST_BUSH_FL_T, $fn = 48);
            cylinder(d = MAST_BUSH_OD, h = MAST_BUSH_FL_T + len, $fn = 40);
        }
        translate([0, 0, -1])
            cylinder(d = MAST_OD, h = len + MAST_BUSH_FL_T + 2, $fn = 32);
    }
}

/** Both of them in the bot's frame: in from each end of the hub, collars
 *  facing each other on their own counterbores. */
module mast_bushings() {
    translate([0, PLATE_FRONT_Y, CAR_Z]) mast_bushing();
    translate([0, PLATE_FRONT_Y + cage_len(), CAR_Z]) rotate([180, 0, 0])
        mast_bushing();
}

// The mast: a steel tube rooted in the chassis, carrying the magazine's hub
// and ending in the core bracket's clamp. The index servo's lead runs inside
// it, and has to, because nothing else leaves the core - see the block at
// MAST_LEAD_W. Drawn in the bot's frame; there is only one of it and only one
// place it can be.
//
// The notch at the foot is the part that is made rather than bought: two saw
// cuts MAST_NOTCH_W apart, as deep as the seat, down to the axis. It is the
// lead's way out of the bore and the only thing that keeps the core group
// from turning the mast in its socket.
//
// Local frame after the rotate: local x is the bot's x, local y is the bot's
// MINUS z, so the channel's direction is MAST_LEAD_ANGLE - 90 about local z.
// At the 90 deg the channel actually runs, that is nothing - but a drawing
// that is only right for one value of a constant is not right.
module mast() {
    translate([0, MAST_Y0, CAR_Z]) rotate([-90, 0, 0])
        difference() {
            cylinder(d = MAST_OD, h = MAST_Y1 - MAST_Y0);
            translate([0, 0, -1]) cylinder(d = MAST_ID, h = MAST_Y1 - MAST_Y0 + 2);
            rotate([0, 0, MAST_LEAD_ANGLE - 90])
                translate([0, -MAST_NOTCH_W / 2, -0.01])
                    cube([MAST_OD, MAST_NOTCH_W, mast_seat_len() + 0.01]);
        }
}

/** The index servo's lead: out of the mast's rear end behind the bracket's
 *  clamp, down the bore, out through the notch at the foot and along the
 *  channel to the board's inner edge. It is drawn because an assembly view
 *  then shows whether there is a way out at all. There was not, until
 *  2026-11-24: the seat was blind and the plate had no channel.
 *
 *  In the bore the three wires bundle; in the channel they lie flat side by
 *  side, which is the only way 2 mm of depth takes them, and which is what
 *  the two channel rows in CHECKS are written against. */
module mast_lead() {
    // in the bore, the whole length of the tube
    translate([0, MAST_Y0, CAR_Z]) rotate([-90, 0, 0])
        cylinder(d = lead_bundle_d(), h = MAST_Y1 - MAST_Y0, $fn = 20);
    // and out along the channel, flat on its floor. The offset is across the
    // channel, which is MAST_LEAD_ANGLE turned by 90 deg.
    for (k = [-1, 0, 1])
        let (o = k * MAST_LEAD_D * [cos(MAST_LEAD_ANGLE), -sin(MAST_LEAD_ANGLE)])
        hull() for (r = [0, mast_lead_r1()]) let (q = mast_lead_xz(r) + o)
            translate([q[0], MAST_Y0, q[1]]) rotate([-90, 0, 0])
                cylinder(d = MAST_LEAD_D, h = MAST_LEAD_D, $fn = 16);
}

// A pen's clamped collar, behind the rear plate: the return spring's seat,
// what the plunger pushes, and what comes out with the pen.
module pen_collar(od = COLLAR_OD, w = 7) {
    rotate([-90, 0, 0]) difference() {
        cylinder(d = od, h = w, $fn = 40);
        translate([0, 0, -1]) cylinder(d = PEN_D, h = w + 2, $fn = 32);
    }
}

// --------------------------------------------------------------------------
// The own board: a rectangle with a round hole for the carousel, plus the
// three things on it that stand out far enough to decide where a cable may
// go. The XIAO's envelope is measured (hardware/pcb/libs/3dmodels); the
// other two come from the footprints in hardware/pcb-85x60.
//
// Datum: centred on the MAGAZINE axis, x/y as the bot's x/z, copper plane at
// z = 0 and components towards +z. Left handed like the printed plates, so
// pcb() carries the one mirror that pays for it - the handedness note in
// scribbler_config.scad says why.

/** The outline, in the bot's x/z plane about the magazine axis: a rounded
 *  rectangle, the carousel's hole, and the three roller posts coming
 *  through. The hole reaches past the top edge, so the board is a U - which
 *  costs nothing, because nothing needs the material above the carousel and
 *  the two arms of the U meet round the bottom, where everything is. */
module board_2d() {
    difference() {
        offset(r = BOARD_FILLET, $fn = 32)
            translate([-BOARD_W / 2 + BOARD_FILLET, -BOARD_DOWN + BOARD_FILLET])
                square([BOARD_W - 2 * BOARD_FILLET,
                        board_h() - 2 * BOARD_FILLET]);
        circle(r = BOARD_HOLE_R, $fn = 128);
        for (i = [0 : ROLLER_N - 1])
            let(f = roller_foot_xz(i))
                translate([f[0], f[1] - CAR_Z]) circle(d = POST_CLEAR);
    }
}

module pcb() {
    mirror([0, 1, 0]) {
        color([0.05, 0.33, 0.17]) linear_extrude(height = BOARD_T) board_2d();
        // J1, USB-C: at the bottom on x = 0, facing down, overhanging the edge
        color([0.76, 0.77, 0.79])
            translate([-4.5, -BOARD_DOWN - 4.0, BOARD_T]) cube([9.0, 8.0, 3.3]);
        // J9, microSD, on the left edge where a card can be reached
        color([0.80, 0.80, 0.82])
            translate(board_sd_at() - [SDCARD[0] / 2, SDCARD[1] / 2])
                translate([0, 0, BOARD_T]) cube(SDCARD);
        // U4, the XIAO, in the bottom right corner - the area the rectangle
        // bought, and the only place on the board it fits whole
        color([0.12, 0.12, 0.14])
            translate(board_xiao_at() - [XIAO[0] / 2, XIAO[1] / 2])
                translate([0, 0, BOARD_T]) cube(XIAO);
    }
}

/** The board in the bot's frame, on standoffs off the chassis lobe's rim.
 *  This is the one place its position is written down. */
module board() {
    translate([0, board_y(), CAR_Z]) rotate([-90, 0, 0]) pcb();
}

/** One belt idler in the bot's frame: a 623ZZ inboard of its pulley, level
 *  with the pulley's axis, centred on the belt. sx = -1 is the left one. */
module belt_idler(sx) {
    p = idler_xz(sx);
    translate([p[0], BELT_Y - IDLER_W / 2, p[1]]) bearing_623zz();
}

/** The first stretch of the power cable, drawn where it would really go: out
 *  of the socket and then straight along z, because that is what a cable does
 *  when nothing holds it. A keep-out, not a part - and drawn because here the
 *  picture is the argument. */
module usb_cable(len = 130) {
    p = usb_xz();
    color([0.88, 0.16, 0.14, 0.55])
        translate([p[0], board_y() + BOARD_T + 1.65, p[1]])
            rotate([usb_dir() < 0 ? 180 : 0, 0, 0])
                cylinder(d = USB_CABLE_D, h = len, $fn = 16);
}
