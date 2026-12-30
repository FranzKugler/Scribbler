// Shared dimensions and helpers for all printed parts of the wall plotter.
// Anything that affects two or more parts lives here. Dimensions of a single part
// are at the top of its own file.
//
// Coordinates: x = across, y = up, z = distance from the wall.
// The origin is the centre of the active pen on the wall. All dimensions in mm.

include <BOSL2/std.scad>
include <BOSL2/rounding.scad>  // older BOSL2 versions do not load this from std.scad

$fa = 3;
$fs = 0.35;

/* [Hidden] */
eps = 0.01;

// --- Housing -------------------------------------------------------------
z_floor   = 1.5;    // rear face of the tray, distance from the wall
z_deck    = 28;     // parting plane between tray and deck
deck_t    = 4;      // deck thickness
z_front_deck    = z_deck + deck_t;

housing_points = [[-89, 25], [-32, 25], [-24, 44], [24, 44], [32, 25], [89, 25],
                   [89, -30], [50, -152], [-50, -152], [-89, -30]];
housing_radius = 7;
function housing_outline() =
    round_corners(housing_points, radius = housing_radius, closed = true);

// Screw posts: 8 x M3 join tray and deck
posts = [[-34, 18], [34, 18], [-80, -31], [80, -31],
        [-62, -78], [62, -78], [-49.2, -133], [49.2, -133]];

// Screws that hold the lift tower to the deck
tower_screws = [[-16, 23], [18, 23], [-16, 36.5], [18, 36.5]];

// Safety eye, stacked in deck and lift tower
eye_pos = [0, 53];
eye_d   = 6.5;

// --- Screws --------------------------------------------------------------
m3_clearance = 3.4;
m3_countersink  = 6.4;
m2_clearance = 2.4;
m2_countersink = 4.3;  // for heads of 3.8 mm, ISO 7046 or ISO 14581
m3_insert    = 4;     // hole for an M3 x 4 heat-set insert

// --- Drum axle and bushings (measured, already in stock) -----------------
drum_y   = -28;    // drum axle below the active pen
axle_d     = 6;
axle_len   = 57.5;   // solid shaft after cutting to length, +/- 0.5
axle_thread   = 4;      // M4 at the rear end only, towards the wall
bush_id   = 6;
bush_od   = 8;
bush_len  = 8;      // overall length including flange
bush_flange = 1;      // flange thickness

// --- Geneva drive --------------------------------------------------------
// Only checked in simulation, test print drum and driver first (../description.md)
pens      = 6;      // only 6 is fully designed
pen_r     = 28;     // pitch radius of the pens
centre_dist = 52;     // drum to driver
crank_r    = centre_dist * sin(180 / pens);
wheel_r       = centre_dist * cos(180 / pens);
crank_pin_d = 4;    // dowel pin 4 x 10
driver_y   = drum_y - centre_dist;

// --- Horn of the turret servo (driver), fit confirmed with the test piece --
// Measured with the horn pushed fully onto the shaft:
// from the front face of the servo flange to the outer face of the horn arms (not of the hub).
horn_face   = 12.9;    // [10.5:0.1:16]
horn_hole_r = 7.5;    // shaft centre to the screw hole in the horn arm, measured
horn_hub_d  = 8;      // diameter of the hub, measured
horn_hub_l  = 10;     // length of the raised part along the long arms, measured
horn_bore   = 5.4;    // open bore for the centre screw, its 3.2 mm head sits on the horn
horn_long_hole_r = 8.5;  // shaft centre to the second hole of the long arms
horn_hub_h  = 1;      // height of the hub above the outer face of the arms, measured
horn_arm_w  = 3.8;    // width of the short arms, from a photo on squared paper
horn_long_w = 6.3;    // width of the long arms 4 mm from the centre, from the same photo
horn_long_w3 = 5.3;   // width of the long arms at the third hole, 11.2 mm from the centre
horn_fit    = 0.3;    // clearance of the arms in the pocket, both sides together
horn_pilot  = 1.4;     // pilot hole for a 1.7 x 6 self-tapping screw
horn_pocket = 2.5;    // depth of the pocket, the horn arms sit on its floor

// --- Horn of the lift servo (lever), fit confirmed with the test piece -----
// Arms and holes are read from a photo on 5 mm squared paper, about 0.2 mm accurate.
// Height, arm thickness, ring and centre screw are measured. The arms are 2.1 mm thick.
lift_face   = 13.2;   // [10.5:0.1:16] front face of the servo flange to the outer face of the arms
lift_hub_d  = 7;      // diameter of the raised ring on the outer face
lift_hub_h  = 0.5;    // height of the raised ring above the outer face of the arms
lift_bore   = 5.4;    // open bore for the M2.5 centre screw, its 4.2 mm head sits on the horn
lift_arm_w  = 3.7;    // width of the short arms
lift_tip    = 8.6;    // shaft centre to the tip of the short arms
lift_hole_r = 6.5;    // shaft centre to the outer hole of the short arms
lift_long_w = 6.4;    // width of the arm with 7 holes, 4 mm from the centre
lift_long_w3 = 4.9;   // width of the arm with 7 holes at its fourth hole, 11.2 mm from the centre
lift_long_hole_r = 9.1;  // shaft centre to the third hole of the arm with 7 holes

// true = current 3D build, false = old version that could jam
drive_clearance = true;

slot_w      = drive_clearance ? 4.6  : 4.4;   // slot width for the 4 mm pin
lock_r        = drive_clearance ? 13.5 : 13.4;  // locking arcs of the drum
disc_r      = 13.05;                        // locking disc of the driver
slot_extra = drive_clearance ? 1    : 0;     // slot extended towards the axle
pin_tip_gap     = drive_clearance ? 0.8  : 0;     // clearance below the pin tip
funnel       = drive_clearance ? 1.2  : 0.8;   // widening at the slot mouth, per side
disc_taper = drive_clearance ? 0.3 : 0;     // locking disc tapers off towards the horns
disc_relief    = drive_clearance ? 1.6  : 0.9;   // clearance between wheel rim and locking disc

// --- Circuit board (from the board's STEP file) --------------------------
board_size = [85, 60];
board_centre   = [0, -118.4];   // top edge stays below the turret servo
board_grid  = [78, 53];      // four 2.2 mm holes for M2
board_z       = 8;             // rear face of the board, distance from the wall
board_t       = 1.6;           // the layer stack in the STEP file (2.54) was wrong

// --- Magnets 6 x 3 mm (drum, deck and cover) ------------------------------
magnet_hole  = 6.1;
magnet_depth = 3.1;

// --- Wall glides, self-adhesive PTFE ---------------------------------------
glide_d = 20;       // diameter
glide_t = 6;        // thickness including adhesive, 2.5 to 6
glide_pos = [[74, 11], [22, -128]];   // mirrored, the lower pair stays clear of the air slots

// --- Hall sensor ---------------------------------------------------------
magnet_r = 14;        // radius of the magnets in the drum, the sensor in the tray sits below it

// --- Cover and display ---------------------------------------------------
cover_magnets = [[-44.5, 7], [44.5, 7], [-44.5, -107], [44.5, -107]];  // one 6 x 3 pair each
cover_pins  = [[-44.5, -3], [44.5, -3], [-44.5, -97], [44.5, -97]];  // locate the cover
display_y      = -88.6;   // image centre
display_w      = 34.3;    // width of the display board, across the pin header. Measure your own module!
display_t      = 3;       // glass and board together
cover_inner_z     = 91;      // inner face of the cover front, distance from the wall
function cover_outline() = round_corners(
    [[-52, 16], [-37, 47], [37, 47], [52, 16], [52, -114], [-52, -114]], radius = 6, closed = true);
cover_border = 2;          // the deck stands out this far around the cover at the top
cover_notch  = [40, 39];   // notch in the top wall for tower foot and safety eye: width, distance from the wall

// --- Common outline of tray and deck --------------------------------------
// The housing plus two shoulders that close the cover at the rear.
// Growing and shrinking by 3 mm rounds the inner corners.
function close_corners(path) = offset(offset(path, r = 3, closed = true), r = -3, closed = true);
function body_outline() = close_corners(union([housing_outline()],
    intersection([offset(cover_outline(), r = cover_border, closed = true)], [move([0, 60], rect([140, 100]))]))[0]);
// The tray steps back below the safety eye, so that there is room for the 6 mm cord
function tray_outline() = close_corners(offset(offset(
    difference([body_outline()], [[[-21, 50], [-15, 44], [15, 44], [21, 50]]])[0],
    r = -2, closed = true), r = 2, closed = true));

// Overlapping edge: a lip on the deck reaches over a step in the wall of the tray
lap_h     = 2;      // height of the step
lap_t     = 1.2;    // thickness of the lip
lap_gap   = 0.2;    // clearance to the side and at the end of the lip

// --- Hidden ballast ------------------------------------------------------
// Two printed M12 studs inside the cover, each carries two M12 nuts, the second locks the first.
// 18 or 19 mm across flats both fit. Try the thread with ballast_test.scad.
ballast_pos  = [[-37, -68], [37, -68]];  // 2.5 mm to the union nuts of the turning drum
ballast_d    = 11.6;    // [11.4:0.05:11.9] outer size of the thread, 12 mm minus clearance for ABS
ballast_pitch = 1.75;   // M12 coarse thread
ballast_len  = 23;      // room for two nuts up to 10.8 mm thick
ballast_bore = 3.2;     // gives the slicer more walls, so that the stud prints solid

// Stud, stands on z = 0 and points up. Needs BOSL2/threading.scad
module ballast_stud() {
    difference() {
        union() {
            translate([0, 0, 1]) threaded_rod(d = ballast_d, l = ballast_len - 1, pitch = ballast_pitch,
                bevel2 = true, blunt_start = false, anchor = BOTTOM);
            // Solid root, the chamfer of the nut clears it
            translate([0, 0, -0.2]) cylinder(d1 = ballast_d, d2 = ballast_d - 2.15, h = 1.3);
            translate([0, 0, -0.2]) cylinder(d = ballast_d - 2.15, h = 3);
        }
        translate([0, 0, eps]) cylinder(d = ballast_bore, h = ballast_len + 1);
    }
}

// --- Pen sleeve, nut, insert ---------------------------------------------
sleeve_d  = 17;       // slides in the drum
ring_groove_r = 7.6;      // bottom of the groove for the printed retaining ring
spring_r   = 14.5;     // radius of the return springs around the drum axle
thread_pitch     = 2;        // pitch of the union nut
thread_d     = 22;       // external thread of the sleeve
thread_depth = 1;

// --- Cables --------------------------------------------------------------
// Clips for cable ties: a half cylinder with a groove for the cable and a tunnel for the tie.
// [x, y, direction of the cable in degrees, size]
clip_large = 5;       // motor cable, on the right together with the lift servo cable
clip_small = 4;       // servo, display and Hall sensor cables
tie_w = 4;            // tunnel for ties up to 3.6 mm wide
tie_h = 2;

// Shaft for the lift servo cable, right of the lift tower and through the deck.
// A 3-pin servo plug (7.7 x 2.6 mm) fits through it.
lift_duct_pos  = [25.2, 25.8];
lift_duct_size = [4, 9];

// Clip, stands on z = 0 and points up, the cable runs along x
module cable_clip(r = clip_small, l = 9) {
    h = r + 1;                 // height
    groove_r = r * 0.6;
    floor_h = tie_h + 1.4;     // bottom of the groove above the deck
    difference() {
        rotate([90, 0, 90]) translate([0, 0, -l / 2]) linear_extrude(l) difference() {
            union() {
                translate([0, 1]) intersection() { circle(r = r); translate([-r, 0]) square([2 * r, r]); }
                translate([-r, -0.2]) square([2 * r, 1.2 + eps]);
            }
            translate([0, floor_h + groove_r]) circle(r = groove_r);
            translate([-r, h - 0.5]) square([2 * r, 2]);
        }
        translate([-tie_w / 2, -r - 1, 0]) cube([tie_w, 2 * r + 2, tie_h]);
    }
}

// --- Helpers -------------------------------------------------------------
module mirror_x() { children(); mirror([1, 0, 0]) children(); }

// Slot from a to b, d2 tapers the far end
module slot2d(a, b, d, d2 = undef) {
    hull() {
        translate(a) circle(d = d);
        translate(b) circle(d = is_undef(d2) ? d : d2);
    }
}

// Long arms of the cross horn, they taper outwards. Pocket up to l1 above and l2 below the centre
module horn_long_2d(l1, l2, w = horn_long_w, w3 = horn_long_w3) {
    slope = (w - w3) / 7.2 / 2;
    half = (w + horn_fit) / 2 + 4 * slope;
    for (e = [[1, l1], [-1, l2]]) if (e[1] > 0)
        polygon([[-half, 0], [-half + e[1] * slope, e[0] * e[1]], [half - e[1] * slope, e[0] * e[1]], [half, 0]]);
}

module rect2d(size, centre = [0, 0], r = 0) {
    translate(centre) rect(size, rounding = r);
}

// Adds or cuts between two distances from the wall
module layer(z0, z1) { translate([0, 0, z0]) linear_extrude(z1 - z0, convexity = 10) children(); }

// Sketch in (distance from wall, height), extruded along x from x0 to x1
module sideways(x0, x1) {
    translate([x1, 0, 0]) rotate([0, -90, 0])
        linear_extrude(x1 - x0, convexity = 10) children();
}

// Sketch in (x, distance from wall), extruded upwards from y0 to y1
module upward(y0, y1) {
    translate([0, y1, 0]) rotate([90, 0, 0])
        linear_extrude(y1 - y0, convexity = 10) children();
}

// 90 degree countersink with head diameter d_head in the plane z
module countersink(z, d_head, d_hole) {
    h = (d_head - d_hole) / 2;
    translate([0, 0, z - h]) cylinder(d1 = d_hole, d2 = d_head, h = h);
    translate([0, 0, z - eps]) cylinder(d = d_head, h = 1);
}
