/**
 * shell
 * The chassis: one plate in the x/z plane at the very front, with everything
 * else hanging off the back of it.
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
 * What it is not: finished. It has no cut-outs for USB, the card or the
 * display, because where those sit on the board has not been looked at yet,
 * and no lid. The motor carriers are a separate part and not drawn here.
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
BOSS_D  = 7.5;
POST_D  = 9.0;
WINDOW_R = 4.0;         // corner radius of the lightening windows
SPINE_Z0 = 18.0;        // how far the body reaches down into the lobe

// Local frame of the printed part: x and y as in the bot's x and z, z = 0 at
// the chassis's own front face and +z into the room. That frame is left
// handed, so chassis_part() carries the one mirror that pays for it - see the
// handedness note in scribbler_config.scad. Without it the plate is placed
// upside down and nothing says so: the lobe lands above the motors and the
// working pen's hole 40 mm above the axes.

// ------------------------------------------------------------- outline ----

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
}

// The lobe is mostly air: hub, four arms, rim. Everything else of the circle
// comes out, which is 40 g of plate that would otherwise hang 76 mm below the
// pulley axes.
module lobe_keep_2d() {
    translate([0, CAR_Z]) {
        circle(d = HUB_OD + 12);
        difference() {
            circle(r = CHASSIS_R_LOW);
            circle(r = CHASSIS_R_LOW - CHASSIS_RIM);
        }
        for (i = [0 : PEN_COUNT - 1]) rotate(-station_angle(i))
            translate([-CHASSIS_SPOKE / 2, 0]) square([CHASSIS_SPOKE, CHASSIS_R_LOW]);
    }
}

module plate_2d() {
    difference() {
        outline_2d();
        // Open out the lobe, below where the body's spine joins it.
        intersection() {
            difference() {
                translate([0, CAR_Z]) circle(r = CHASSIS_R_LOW + 1);
                lobe_keep_2d();
            }
            translate([-CHASSIS_R_LOW - 1, CAR_Z - CHASSIS_R_LOW - 1])
                square([2 * CHASSIS_R_LOW + 2, CHASSIS_R_LOW + 1 + SPINE_Z0]);
        }
        // two windows: behind the board, and in the spine between the lobe
        // and the motors. Both clear of the roller posts.
        offset(r = WINDOW_R) offset(delta = -WINDOW_R) {
            // It stops 6 mm short of the board's top edge, not 8: above
            // that is the upper wall pad at z = 80, and a pad wants plate
            // behind it rather than a window.
            translate([-board_w() / 2 + 10, BOARD_Z0 + 8])
                square([board_w() - 20, board_h() - 22]);
            translate([-28, CAR_Z + SPINE_Z0 + 4]) square([56, 26]);
        }
    }
}

// ------------------------------------------------------------- the part ---

module chassis_part() {
    mirror([0, 1, 0]) difference() {
        union() {
            linear_extrude(height = CHASSIS_T) plate_2d();
            // the mast's root, standing off the back face
            translate([0, CAR_Z, 0]) cylinder(d = HUB_OD, h = CHASSIS_T + 1.5);
            // the three pads that slide on the wall
            for (p = PAD_AT) translate([p[0], p[1], -PAD_H])
                cylinder(d1 = PAD_D, d2 = PAD_D + 2, h = PAD_H + 0.01);
            // posts out to the roller brackets
            for (i = [0 : ROLLER_N - 1]) {
                f = roller_foot_xz(i);
                translate([f[0], f[1], 0])
                    cylinder(d = POST_D, h = roller_foot_y() - CHASSIS_Y);
            }
            // standoffs for the board
            for (h = board_holes()) translate([h[0], h[1], 0])
                cylinder(d = BOSS_D, h = CHASSIS_T + BOARD_STANDOFF);
            // the motors' four mounting bosses each
            for (sx = [-1, 1], hx = [-15.5, 15.5], hz = [-15.5, 15.5])
                translate([sx * AXIS_DX / 2 + hx, hz, 0])
                    cylinder(d = BOSS_D, h = CHASSIS_T);
            // the two bosses the plunger rail's foot stands on, straight
            // above the magazine axis at the rail's own radius
            for (sx = [-1, 1])
                translate([sx * PLU_FOOT_PITCH / 2, CAR_Z + PLU_R, 0])
                    cylinder(d = BOSS_D, h = CHASSIS_T + PLU_FOOT_LIFT);
        }
        // the working pen passes through the arm that points at station 0
        translate([0, -PEN_DROP, -PAD_H - 1])
            cylinder(d = PEN_HOLE_D, h = CHASSIS_T + PAD_H + 2);
        // the mast itself
        translate([0, CAR_Z, -PAD_H - 1])
            cylinder(d = MAST_OD + 0.1, h = CHASSIS_T + PAD_H + 6);
        // every bolt through the plate
        for (h = board_holes()) translate([h[0], h[1], -1])
            cylinder(d = board_hole(), h = CHASSIS_T + BOARD_STANDOFF + 2);
        for (i = [0 : ROLLER_N - 1]) {
            f = roller_foot_xz(i);
            translate([f[0], f[1], -1]) cylinder(d = M3, h = 60);
        }
        for (sx = [-1, 1], hx = [-15.5, 15.5], hz = [-15.5, 15.5])
            translate([sx * AXIS_DX / 2 + hx, hz, -1]) cylinder(d = M3, h = CHASSIS_T + 2);
        // blind holes for the rail's two M3 inserts, from the back face
        for (sx = [-1, 1])
            translate([sx * PLU_FOOT_PITCH / 2, CAR_Z + PLU_R, CHASSIS_T + PLU_FOOT_LIFT - 4.2])
                cylinder(d = 4.2, h = 5);
        // the motor shafts and pulleys come through
        for (sx = [-1, 1]) translate([sx * AXIS_DX / 2, 0, -1])
            cylinder(d = PULLEY_HUB_D + 4, h = CHASSIS_T + 2);
    }
}

/** In the bot's frame: the plate's front face at y = CHASSIS_Y. */
module chassis() {
    translate([0, CHASSIS_Y, 0]) rotate([-90, 0, 0]) chassis_part();
}

// openscad -o chassis.stl --export-format binstl -D PART=\"chassis\" shell.scad
PART = "chassis";
if (PART == "chassis") chassis_part();
else if (PART == "outline") linear_extrude(height = 1) plate_2d();
