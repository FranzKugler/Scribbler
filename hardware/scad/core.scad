/**
 * core
 * Everything that lives inside the ring of pen shafts: the bracket on the
 * mast's rear end, the Geneva wheel on the magazine's hub, and the crank on
 * the servo's horn.
 *
 * The whole group has to stay inside radius 31 of the magazine axis - that is
 * where the pen shafts start, and they sweep every angle. scribbler_config
 * checks it; core_radius() below is what it checks.
 *
 * Depths, front to back: magnets flush in the rear disc at 48,5, hall at 50,
 * Geneva wheel and the crank's locking boss sharing 56,5 to 62,5, the crank's
 * arm plate 63 to 69, the servo plate 69 to 72,5, the servo behind it. The
 * mast ends in that plate.
 *
 * What it is not: fastener-complete. The servo pocket is drawn to the
 * datasheet's outline, and the tab plane of a real FS90R wants measuring
 * before the first print - the vendor mesh in hardware/stl has it, but which
 * face the tabs actually bear on depends on the horn that comes with it.
 *
 * @author   Franz Kugler / franz _AT_ franz _MINUS_ kugler _DOT_ de
 * @version  1.1
 * @created  22.11.2026
 * @updated  23.11.2026
 */

include <scribbler_config.scad>
use <geneva.scad>
use <vitamins.scad>

$fa = 2; $fs = 0.4;

CLAMP_OD   = 12.0;        // split clamp round the mast
CLAMP_L    = 14.0;        // behind the plate; MAST_Y1 is set to match
CLAMP_SLOT =  1.6;
M3         =  3.2;
HALL_W     =  5.4;        // pocket for an SS49E in TO-92
HALL_T     =  4.4;
FINGER_T   =  4.0;

CRANK_XZ   = crank_xz();  // [x, z] of the crank axis, GEN_A below the magazine

// How far all this reaches from the magazine axis is checked in
// scribbler_config, not here: crank_reach() and servo_reach() against
// core_free(). One place, so the drawing and the check cannot drift apart.

// ------------------------------------------------------- the bracket ------
//
// Local frame: x and y as in the bot's x and z, origin on the magazine axis,
// z = 0 at the plate's front face. Left handed, so core_bracket() carries one
// mirror - the handedness note in scribbler_config.scad says why. Without it
// the bracket reaches up from the magazine axis while the crank hangs below
// it, and the servo shelf is nowhere near the servo.

module bracket_plate_2d() {
    hull() {
        circle(d = CLAMP_OD);
        translate([CRANK_XZ[0], CRANK_XZ[1] - CAR_Z]) circle(d = 16);
    }
    // a shelf for the servo's tabs, along the body
    translate([FS90R_SHAFT_X - FS90R[0] / 2, CRANK_XZ[1] - CAR_Z - FS90R[1] / 2 - 2])
        square([FS90R[0], FS90R[1] + 4]);
}

module servo_pocket() {
    translate([FS90R_SHAFT_X - FS90R[0] / 2 + 0.3, CRANK_XZ[1] - CAR_Z - FS90R[1] / 2 - 0.3, -1])
        cube([FS90R[0] - 0.6, FS90R[1] + 0.6, SERVO_PLATE_T + 2]);
    // the two tab screws, on the body's centre line, 2,5 mm outside it
    for (sx = [-1, 1])
        translate([CRANK_XZ[0] + sx * (FS90R[0] / 2 + 2.5) + FS90R_SHAFT_X,
                   CRANK_XZ[1] - CAR_Z, -1])
            cylinder(d = M3, h = SERVO_PLATE_T + 2);
}

module core_bracket() {
    mirror([0, 1, 0]) difference() {
        union() {
            linear_extrude(height = SERVO_PLATE_T) bracket_plate_2d();
            // The clamp stands BEHIND the plate. Forward of it is the Geneva
            // wheel's plane, and a 12 mm boss at radius 6 would sit straight
            // in the wheel's path.
            cylinder(d = CLAMP_OD, h = CLAMP_L);
            // the finger that holds the hall sensor over the magnets
            rotate([0, 0, 90 - HALL_ANGLE]) {
                translate([MAGNET_R - FINGER_T / 2, -FINGER_T / 2,
                           -(SERVO_PLATE_Y - HALL_Y)])
                    cube([FINGER_T, FINGER_T, SERVO_PLATE_Y - HALL_Y + 1]);
                translate([0, -FINGER_T / 2, -2]) cube([MAGNET_R, FINGER_T, 2]);
            }
        }
        // the mast, and the pinch that clamps it
        translate([0, 0, -3]) cylinder(d = MAST_OD + 0.15, h = CLAMP_L + 6);
        translate([-CLAMP_SLOT / 2, 0, 0]) cube([CLAMP_SLOT, CLAMP_OD, CLAMP_L + 1]);
        translate([0, CLAMP_OD / 2 + 1, CLAMP_L - 4]) rotate([90, 0, 0])
            cylinder(d = M3, h = CLAMP_OD + 2);
        // the crank's shaft passes through to the servo
        translate([CRANK_XZ[0], CRANK_XZ[1] - CAR_Z, -1])
            cylinder(d = 10, h = SERVO_PLATE_T + 2);
        servo_pocket();
        // The hall sensor, sensing face towards the magazine. Same angle as
        // the finger above it - these two had opposite signs, which only
        // HALL_ANGLE = 90 kept from showing.
        rotate([0, 0, 90 - HALL_ANGLE])
            translate([MAGNET_R - HALL_W / 2, -HALL_T / 2, -(SERVO_PLATE_Y - HALL_Y) - 0.5])
                cube([HALL_W, HALL_T, 6]);
    }
}

// ------------------------------------------------------ in the bot ---------

/** The Geneva wheel, bored for the magazine's hub stub. */
module geneva_wheel_part() {
    difference() {
        gen_wheel(bore = HUB_STUB_OD + 0.3);
        // a flat, so the wheel and the magazine cannot creep apart
        translate([-HUB_STUB_OD / 2, HUB_STUB_OD / 2 - 0.8, -1])
            cube([HUB_STUB_OD, 1, GEN_W + 2]);
    }
}

// One module per part rather than one for the group, because an assembly
// wants to colour them apart and a colour set on the outside of a group
// cannot be undone from inside it.

/** The Geneva wheel on the magazine's hub, in its own plane. */
module core_wheel_at(rot = 0) {
    translate([0, GEN_Y, CAR_Z]) rotate([-90, 0, 0]) rotate([0, 0, rot])
        geneva_wheel_part();
}

/** The crank: boss in the wheel's plane, arm plate behind it. Its local +z
 *  points towards the wall, so the arm ends up at the back. */
module core_crank_at(crank = 0) {
    translate([CRANK_XZ[0], GEN_Y + GEN_W, CRANK_XZ[1]]) rotate([90, 0, 0])
        rotate([0, 0, -crank]) gen_crank(bore = 3.2);
}

/** The bracket that holds the mast and carries the servo. */
module core_bracket_at() {
    translate([0, SERVO_PLATE_Y, CAR_Z]) rotate([-90, 0, 0]) core_bracket();
}

module core_servo_at() {
    translate([CRANK_XZ[0], SERVO_PLATE_Y, CRANK_XZ[1]]) servo_fs90r();
}

/** Same angle convention as station_xz: measured from +z towards +x. */
module core_hall_at() {
    translate([MAGNET_R * sin(HALL_ANGLE), HALL_Y, CAR_Z + MAGNET_R * cos(HALL_ANGLE)])
        hall_ss49e();
}

module core(crank = 0, rot = 0) {
    core_wheel_at(rot);
    core_crank_at(crank);
    core_bracket_at();
    core_servo_at();
    core_hall_at();
}

// openscad -o core_bracket.stl --export-format binstl -D PART=\"bracket\" core.scad
PART = "bracket";
if (PART == "bracket") core_bracket();
else if (PART == "wheel") geneva_wheel_part();
else if (PART == "assembly") core();
