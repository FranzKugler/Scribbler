/**
 * scribbler_geometry
 * The collision model: everything that may not touch anything else, drawn in
 * one frame, plus the numeric report that says whether it does.
 *
 * Nothing here is printable. These are keep-out bodies - motors, pulleys, the
 * wedge each belt sweeps, the full length of every pen shaft, the magazine,
 * the index drive, the mast. Turn $t and the magazine indexes through the real
 * Geneva motion, so a fouling pair shows itself instead of having to be
 * guessed at.
 *
 * Run it headless for the report alone:
 *   openscad -o /dev/null hardware/scad/scribbler_geometry.scad
 *
 * What it is not: an assembly. No screws, no shell, no printed part.
 *
 * @author   Franz Kugler / franz _AT_ franz _MINUS_ kugler _DOT_ de
 * @version  1.1
 * @created  22.11.2026
 * @updated  23.11.2026
 */

include <scribbler_config.scad>
use <vitamins.scad>
use <geneva.scad>
use <magazine.scad>
use <core.scad>
use <shell.scad>
use <mounts.scad>
use <plunger.scad>

SHOW_BELT   = true;
SHOW_BOARD  = true;       // the board and the cable it is powered through
SHOW_FREE   = false;      // draw the plunger pulled back instead of drawing
SHOW_SHELL  = true;
SHOW_LONG   = true;       // the 130 mm tails as well as the 90 mm ones
CRANK_TURNS = 2;          // turns of the crank over one animation cycle
// false draws the keep-out bodies the checks are written against; true draws
// the printed parts in their place. Both have to live in the same space, so
// a part that outgrows its keep-out shows up as soon as the two are compared.
SHOW_PARTS  = false;

$fa = 3; $fs = 0.6;

C_KEEPOUT = [0.85, 0.45, 0.20, 0.35];
C_MOVING  = [0.78, 0.33, 0.14, 0.75];
C_FIXED   = [0.05, 0.49, 0.44, 0.85];
C_BOUGHT  = [0.42, 0.47, 0.52, 0.80];

crank_deg = 360 * CRANK_TURNS * $t;
car_rot   = gen_total_angle(crank_deg);

// Two of the four pens are the long ones, so a tail that stands out behind is
// always in the picture.
function pen_len(i) = (SHOW_LONG && i % 2 == 0) ? PEN_LEN_LONG : PEN_LEN_SHORT;

// ------------------------------------------------------------- the bot ------

module motors() {
    for (sx = [-1, 1])
        translate([sx * AXIS_DX / 2, MOTOR_FACE_Y, 0])
            color(C_BOUGHT) nema17();
}

// Placed on the belt plane itself - that is the pulley's datum. Each one has
// its idler inboard of it, which is what gives the belt any wrap at all.
module pulleys() {
    for (sx = [-1, 1]) {
        translate([sx * AXIS_DX / 2, BELT_Y, 0])
            color(C_BOUGHT) gt2_pulley_16t();
        color(C_FIXED) belt_idler(sx);
    }
}

// Each belt leaves its pulley upwards and outwards and runs to an anchor on
// the wall, so it sweeps a wedge in the plane y = BELT_Y. Nothing above the
// pulley axes may cross the vertical through the pulley.
module belt_keepout(reach = 170) {
    for (sx = [-1, 1])
        color(C_KEEPOUT) translate([sx * AXIS_DX / 2, BELT_Y - 1.5, 0])
            rotate([-90, 0, 0]) linear_extrude(height = 3)
                polygon([[0, 0], [0, reach], [sx * reach, reach]]);
}

module shell_outline() {
    color([0.5, 0.56, 0.62, 0.10])
    translate([0, -1, 0]) rotate([-90, 0, 0]) linear_extrude(height = 1)
        polygon([[-CORRIDOR_X, SHELL_BOT_Z], [CORRIDOR_X, SHELL_BOT_Z],
                 [CORRIDOR_X, SHELL_TOP_Z], [-CORRIDOR_X, SHELL_TOP_Z]]);
}

// --------------------------------------------------------- the magazine -----

module magazine_keepout(rot = 0) {
    // the two guide plates
    for (y = [PLATE_FRONT_Y, PLATE_REAR_Y])
        color(C_MOVING) translate([0, y, CAR_Z]) rotate([-90, 0, 0])
            difference() {
                cylinder(r = PLATE_R, h = PLATE_T);
                for (i = [0 : PEN_COUNT - 1]) {
                    p = station_xz(i, rot);
                    translate([p[0], p[1] - CAR_Z, -1])
                        cylinder(d = SLEEVE_BORE, h = PLATE_T + 2, $fn = 24);
                }
                translate([0, 0, -1]) cylinder(d = MAST_OD + 0.6, h = PLATE_T + 2);
            }

    // the pens themselves, tip at the wall, tail free behind. The shaft is the
    // body that decides the whole design, so it is drawn with its clearance.
    for (i = [0 : PEN_COUNT - 1]) {
        p = station_xz(i, rot);
        color(C_MOVING) pen_at(i, rot, pen_len(i), PEN_D + 2 * PEN_CL);
        translate([p[0], COLLAR_Y + (i == 0 ? 0 : PEN_LIFT), p[1]])
            color(C_MOVING) pen_collar(od = COLLAR_OD);
    }
}

// --------------------------------------------------------- the index drive --

module index_drive(crank = 0, rot = 0) {
    cx = crank_xz();
    // Geneva wheel on the magazine's hub
    translate([0, GEN_Y, CAR_Z]) rotate([-90, 0, 0]) rotate([0, 0, rot])
        color(C_MOVING) gen_wheel(bore = MAST_OD + 0.4);
    // crank with its locking disc
    translate([cx[0], GEN_Y, cx[1]]) rotate([-90, 0, 0]) rotate([0, 0, crank])
        color(C_MOVING) gen_crank(bore = 3.2);
    // the servo behind it, lying along x so it stays inside the free core
    translate([cx[0], GEN_Y + GEN_W + 3, cx[1]])
        color(C_BOUGHT) servo_fs90r();
    // what the crank assembly sweeps, for the eye
    translate([cx[0], GEN_Y, cx[1]]) rotate([-90, 0, 0])
        color(C_KEEPOUT) gen_crank_envelope();
}

// On the rim of the rear plate, so nothing reaches in over the pen shafts.
// The brackets are drawn with them: one of them reaching 0,8 mm into the
// collars' track is what moved the foot in front of the rim, and a body that
// caught a collision once gets drawn from then on.
module rollers() {
    for (ang = ROLLER_ANGLES)
        translate([ROLLER_AT * sin(ang), roller_bearing_y(),
                   CAR_Z + ROLLER_AT * cos(ang)])
            color(C_FIXED) bearing_623zz();
    for (i = [0 : len(ROLLER_ANGLES) - 1])
        color(C_FIXED) roller_bracket_at(i);
}

module return_springs(rot = 0) {
    for (i = [0 : PEN_COUNT - 1]) color(C_MOVING) return_spring_at(i, rot);
}

module hall() {
    translate([0, GEN_Y - 4, CAR_Z + 22]) color(C_FIXED) hall_ss49e();
}

// ---------------------------------------------------------------- scene -----

module scene() {
    motors();
    pulleys();
    if (SHOW_BELT) belt_keepout();
    if (SHOW_SHELL) shell_outline();
    if (SHOW_PARTS) {
        color(C_FIXED) chassis();
        color(C_MOVING) magazine(car_rot);
        color(C_MOVING) core(crank_deg, car_rot);
        for (i = [0 : PEN_COUNT - 1]) color(C_MOVING) pen_collar_at(i, car_rot);
        for (i = [0 : PEN_COUNT - 1])
            color(C_MOVING) pen_at(i, car_rot, pen_len(i), PEN_D + 2 * PEN_CL);
    } else {
        magazine_keepout(car_rot);
        index_drive(crank_deg, car_rot);
    }
    color(C_FIXED) mast();
    rollers();
    if (SHOW_BOARD) { board(); usb_cable(); }
    return_springs(car_rot);
    plunger(SHOW_FREE);
    if (!SHOW_PARTS) hall();
    // where the pen has to end up, and the axes midpoint it is measured from
    color([1, 0, 0]) translate([0, 0, -PEN_DROP]) sphere(r = 2.2, $fn = 20);
    color([0.2, 0.2, 0.2]) translate([0, 0, 0]) sphere(r = 1.2, $fn = 16);
}

report();
scene();
