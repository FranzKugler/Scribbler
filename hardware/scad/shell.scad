/**
 * shell
 * The enclosure: a plate in the x/z plane at the very front, a wall standing
 * back off its edge, and a lid that closes it. Two printed parts.
 *
 * There is no clamshell, and that is a consequence of the belts rather than a
 * style. The band y = 0 to 6 is the only depth that is free across the whole
 * width - the belts near the bot are at y > 35, the pulleys start at 27, the
 * motors at 50 - so a plate there may be as wide as Mural's shell and never
 * meet a belt. Any structure further back has to stay inside x = +-44,75
 * above the pulley axes, which is too narrow to reach the motors.
 *
 * The plate is grown from a spider in its lower lobe, the same way the
 * magazine's discs are: hub, four arms, rim. The arm that points at station 0
 * carries the working pen's hole, so the one opening that has to line up with
 * the magazine sits on solid material.
 *
 * Printed face down, 3 mm thick, no support anywhere: every boss stands off
 * the back face and every hole is through.
 *
 * The MOTORS ARE OUTSIDE IT, on six posts that rise from the plate alongside
 * the box rather than through it - scribbler_config.scad says why. The wall's
 * outline is a step: over the plunger's rail in the middle, under the motors
 * outboard, and that costs nothing because printed front face down the
 * outline IS the first layer.
 *
 * What it is not: finished. It has no cut-outs for the card slot or the
 * display, because where those sit on the board has not been looked at yet.
 * The motor carriers - idler and belt chute - are a separate part.
 *
 * Three interfaces it does have to get right, and all three are stated
 * elsewhere so they cannot drift: the three roller brackets' foot plane
 * (ROLLER_Y0, now in FRONT of the rim), the plunger rail's two bosses
 * (PLU_FOOT_PITCH at radius PLU_R), and the board's four holes.
 *
 * @author   Franz Kugler / franz _AT_ franz _MINUS_ kugler _DOT_ de
 * @version  1.0
 * @created  22.11.2026
 * @updated  22.11.2026
 */

include <scribbler_config.scad>
use <mounts.scad>

$fa = 2; $fs = 0.5;

M3      = 3.2;
WINDOW_R = 4.0;         // corner radius of the lightening windows
SPINE_Z0 = 18.0;        // how far the body reaches down into the lobe

/** Local z of a point at the bot's depth y. The part's own z = 0 is the
 *  plate's FRONT face, which is the bot's y = CHASSIS_Y. */
function lz(y) = y - CHASSIS_Y;

// Local frame of the printed part: x and y as in the bot's x and z, z = 0 at
// the chassis's own front face and +z into the room. That frame is left
// handed, so chassis_part() carries the one mirror that pays for it - see the
// handedness note in scribbler_config.scad. Without it the plate is placed
// upside down and nothing says so: the lobe lands above the motors and the
// working pen's hole 40 mm above the axes.

// ------------------------------------------------------------- outline ----

/** The shell's outline at a given half width, rounded. */
module shell_outline(hx) {
    offset(r = SHELL_R, $fn = 32) offset(delta = -SHELL_R)
        polygon(shell_profile(hx));
}

/** The wall's cross-section at a given half width. */
module shell_ring(hx) {
    difference() {
        shell_outline(hx);
        offset(delta = -SHELL_T) shell_outline(hx);
    }
}

// One slice of the outline at a depth, as a wafer - the two hulls below are
// built from these, which is how the 45 deg step from the bay to the rear
// section comes out as one surface instead of a stack of rings.
module shell_wafer(hx, y, h = 0.01, inner = false) {
    translate([0, 0, lz(y)]) linear_extrude(height = h)
        if (inner) offset(delta = -SHELL_T) shell_outline(hx);
        else shell_outline(hx);
}

module shell_wall() {
    yb = SHELL_BAY_Y - SHELL_BAY_RAMP;
    // the bay, round the board
    translate([0, 0, lz(shell_y0())])
        linear_extrude(height = yb - shell_y0()) shell_ring(SHELL_BAY_X);
    // The step, at 45 deg so its outward-facing side prints unsupported.
    // NOT a hull between the two outlines: hull() convexifies, and this
    // outline is not convex - the castle's notch got filled in across the
    // whole step, which put 560 mm3 of wall exactly where the belt bracket's
    // webs run. Found 2026-11-24 by intersecting the two solids. A stack of
    // slices keeps the notch; the steps are 0,4 mm, which is what a slicer
    // would have made of a 45 deg face anyway.
    let (n = ceil(SHELL_BAY_RAMP / 0.4))
        for (i = [0 : n - 1])
            translate([0, 0, lz(yb + i * SHELL_BAY_RAMP / n)])
                linear_extrude(height = SHELL_BAY_RAMP / n + 0.01)
                    shell_ring(SHELL_BAY_X
                               - (SHELL_BAY_X - SHELL_X) * (i + 0.5) / n);
    // and back to the lid
    translate([0, 0, lz(SHELL_BAY_Y)])
        linear_extrude(height = LID_Y - SHELL_BAY_Y) shell_ring(SHELL_X);
    // the bosses the lid's inserts go into, each merged into the wall
    for (b = LID_BOLTS) translate([b[0], b[1], lz(LID_Y) - LID_BOSS_L])
        cylinder(d = INSERT_BOSS_D, h = LID_BOSS_L);
}

/** Six posts from the plate's back face to the motors' mounting face. The
 *  three per motor are motor_bolts()' own - the outer upper one is left out
 *  there because this post would cross the belt plane in the belt's own
 *  quadrant, which is the whole reason that list has three and not four. */
module motor_posts() {
    for (b = motor_bolts())
        translate([b[0], b[1], 0]) cylinder(d = MOTOR_POST_D, h = lz(MOTOR_FACE_Y));
}

module outline_2d() {
    // the lobe round the magazine
    translate([0, CAR_Z]) circle(r = CHASSIS_R_LOW);
    // The body starts inside the lobe, not at its tangent point: meeting a
    // circle at one point is not a joint.
    translate([-CHASSIS_X_MID, CAR_Z + SPINE_Z0])
        square([2 * CHASSIS_X_MID, CHASSIS_TOP - CAR_Z - SPINE_Z0]);
    // the wings that reach the motors' mounting holes
    translate([-CHASSIS_X_WING, -MOTOR_BODY / 2 - 2])
        square([2 * CHASSIS_X_WING, MOTOR_BODY + 4]);
    // and the shell's own footprint, because the wall has to stand on plate
    shell_outline(SHELL_BAY_X);
}

// [D] The plate is SOLID now. It used to be a spider in its lower lobe with
// a window in the spine, because a bare plate pays for every gram it does
// not need - but it is the front face of a closed box now, and a face with
// holes in it is not one. The only opening left is the working pen's.
//
// It costs mass and the mass is welcome: it sits 17 mm below the pulley
// axes and buys pen force, which is the quantity PLAN.md 7.12 made scarce.
module plate_2d() {
    outline_2d();
}

// ------------------------------------------------------------- the part ---

module chassis_part() {
    mirror([0, 1, 0]) difference() {
        union() {
            linear_extrude(height = CHASSIS_T) plate_2d();
            shell_wall();
            motor_posts();
            // the mast's root, standing off the back face
            translate([0, CAR_Z, 0]) cylinder(d = 12, h = CHASSIS_T + MAST_ROOT_H);
            // the three pads that slide on the wall
            for (p = PAD_AT) translate([p[0], p[1], -PAD_H])
                cylinder(d1 = PAD_D, d2 = PAD_D + 2, h = PAD_H + 0.01);
            // posts out to the roller brackets
            for (i = [0 : ROLLER_N - 1]) {
                f = roller_foot_xz(i);
                translate([f[0], f[1], 0])
                    cylinder(d = ROLLER_POST_D, h = roller_foot_y() - CHASSIS_Y);
            }
            // standoffs for the ring board, on the lobe's own rim
            for (h = board_bolts()) translate([h[0], h[1], 0])
                cylinder(d = BOARD_BOSS_D, h = CHASSIS_T + BOARD_STANDOFF);
            // the motors' mounting bosses: three each, see motor_bolts()
            for (b = motor_bolts())
                translate([b[0], b[1], 0]) cylinder(d = BOLT_BOSS_D, h = CHASSIS_T);
            // the two bosses the plunger rail's foot stands on, straight
            // above the magazine axis at the rail's own radius
            for (sx = [-1, 1])
                translate([sx * PLU_FOOT_PITCH / 2, CAR_Z + PLU_R, 0])
                    cylinder(d = BOLT_BOSS_D, h = CHASSIS_T + PLU_FOOT_LIFT);
        }
        // the working pen passes through the plate - and it is the ONLY thing
        // that does. Everything else in this block is a bolt or a blind seat.
        translate([0, -PEN_DROP, -PAD_H - 1])
            cylinder(d = PEN_HOLE_D, h = CHASSIS_T + PAD_H + 2);
        // The mast's front seat, BLIND from the back face: the wall side of
        // the plate stays closed and the one opening in it is the pen's.
        translate([0, CAR_Z, MAST_SEAT_WALL])
            cylinder(d = MAST_OD + 0.1,
                     h = CHASSIS_T + MAST_ROOT_H - MAST_SEAT_WALL + 0.01);
        // and the index servo's lead, out of the core along the plate's back
        // face. It crosses the seat on ONE side, so most of the bore is left
        // to locate the tube and the tube's own notch bears on these walls -
        // the block at MAST_LEAD_W says why that is the whole retention.
        // Floor flush with the seat's, so the lead turns out of the bore
        // without a step; roofed by the drum's front disc 0,5 mm behind.
        hull() for (r = [0, mast_lead_r1()]) let (q = mast_lead_xz(r))
            translate([q[0], q[1], MAST_SEAT_WALL])
                cylinder(d = MAST_LEAD_W,
                         h = CHASSIS_T + MAST_ROOT_H - MAST_SEAT_WALL + 0.01,
                         $fn = 24);
        // every bolt through the plate
        for (h = board_bolts()) translate([h[0], h[1], -1])
            cylinder(d = BOARD_BOLT_D, h = CHASSIS_T + BOARD_STANDOFF + 2);
        for (i = [0 : ROLLER_N - 1]) {
            f = roller_foot_xz(i);
            translate([f[0], f[1], -1]) cylinder(d = M3, h = 60);
        }
        // the motor bolts run the whole length of their posts: M3 x 55 from
        // the front, into the motor's own threads, so the post is only ever
        // in compression and nothing has to be reached from behind
        for (b = motor_bolts())
            translate([b[0], b[1], -1]) cylinder(d = M3, h = lz(MOTOR_FACE_Y) + 2);
        // the lid's inserts, from the back
        for (b = LID_BOLTS)
            translate([b[0], b[1], lz(LID_Y) - INSERT_L])
                cylinder(d = INSERT_D, h = INSERT_L + 1);
        // the plunger servo comes through the castle's +x wall
        let (wx = servo_win_x(), wy = servo_win_y(), wz = servo_win_z())
            translate([wx[0], wz[0], lz(wy[0])])
                cube([wx[1] - wx[0], wz[1] - wz[0], wy[1] - wy[0]]);
        // the chute and its belt cross the side wall; 7.15 says why no
        // angle avoids it
        for (sx = [-1, 1]) let (wz = belt_win_z(), wy = belt_win_y())
            translate([sx * (SHELL_X - SHELL_T - 8), wz[0], lz(wy[0])])
                mirror([sx < 0 ? 1 : 0, 0, 0])
                    cube([SHELL_T + 10, wz[1] - wz[0], wy[1] - wy[0]]);
        // the power cable's way out of the bottom wall, on x = 0
        translate([0, SHELL_BOT + SHELL_T / 2, lz(board_y() + BOARD_T + 2)])
            rotate([-90, 0, 0]) cylinder(d = SHELL_CABLE_D, h = SHELL_T + 2, center = true);
        // blind holes for the rail's two M3 inserts, from the back face
        for (sx = [-1, 1])
            translate([sx * PLU_FOOT_PITCH / 2, CAR_Z + PLU_R,
                       CHASSIS_T + PLU_FOOT_LIFT - INSERT_L])
                cylinder(d = INSERT_D, h = INSERT_L + 0.01);
        // There used to be a ⌀24 clearance hole at each motor axis here. The
        // shaft tip is at y 30,4 and the pulley's hub ends at 27; the plate's
        // back face is at 5. Nothing has ever come through - the holes were
        // left from a layout where the pulley sat further forward.
        // `Pulley hinter der Frontplatte` keeps that true.
    }
}

/** In the bot's frame: the plate's front face at y = CHASSIS_Y. */
module chassis() {
    translate([0, CHASSIS_Y, 0]) rotate([-90, 0, 0]) chassis_part();
}

// --------------------------------------------------------------- lid -----
//
// A flat plate on the shell's rear section with one big round hole in it.
// The hole is sized for LOADING, not for the pens' tails: a collar sweeps
// r 48,5 and the bayonet is fed from behind, so 100 is the number. Drawn in
// the same left-handed x/z frame as the plate, so it carries its own mirror -
// it is not symmetric in z, the step at the top sees to that.

module lid_part() {
    mirror([0, 1, 0]) difference() {
        union() {
            linear_extrude(height = LID_T) shell_outline(SHELL_X);
            // the lip: a ring that drops inside the wall, cut away where the
            // eight bosses already are
            translate([0, 0, -LID_LIP]) linear_extrude(height = LID_LIP) difference() {
                offset(delta = -SHELL_T - LID_LIP_CL) shell_outline(SHELL_X);
                offset(delta = -SHELL_T - LID_LIP_CL - LID_LIP_W) shell_outline(SHELL_X);
                for (b = LID_BOLTS) translate(b) circle(d = INSERT_BOSS_D + 1);
            }
        }
        translate([0, CAR_Z, -1]) cylinder(d = LID_HOLE_D, h = LID_T + 2, $fn = 128);
        for (b = LID_BOLTS) translate([b[0], b[1], -LID_LIP - 1])
            cylinder(d = M3, h = LID_T + LID_LIP + 2);
    }
}

/** In the bot's frame: the plate's front face at y = CHASSIS_Y. */
module lid() {
    translate([0, LID_Y, 0]) rotate([-90, 0, 0]) lid_part();
}

// openscad -o chassis.stl --export-format binstl -D PART=\"chassis\" shell.scad
PART = "chassis";
if (PART == "chassis") chassis_part();
else if (PART == "lid") lid_part();
else if (PART == "outline") linear_extrude(height = 1) plate_2d();
