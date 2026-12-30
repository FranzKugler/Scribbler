// Deck (ABS), 1x
// Carries motors, idler rollers, Geneva servo and lift tower.
// Print: front face down, no supports. The visible side takes on the texture of the bed.
include <config.scad>

/* [Dimensions] */
// Distance from motor axis to centre
motor_x = 64;         // [62:0.5:66]
// Opening for the drum, 82 at most (more would thin the wall to the servo cutout)
window_d = 82;       // [80:0.5:84]
// 45 degree chamfer of the front edge, prints cleanly on the bed
edge_chamfer = 1.2;        // [0:0.1:2]

// Guard between drum and lift servo cable, thickness
guard_t = 1.2;        // [0.8:0.1:1.4]

/* [Output] */
print_bed = true;

servo_pos = [0, driver_y];

// Cable clips on the rear face
clips = [
    // Motor cables, on the right also the lift servo cable
    [-55, -44, 110, clip_large], [-49, -64, 122, clip_large], [-29, -77, 135, clip_large],
    [55, -44, 70, clip_large], [49, -64, 58, clip_large], [29, -77, 45, clip_large],
    // Lift servo: from the shaft past the drum, then down to the servo sockets.
    // No clip right below the shaft: it would weaken the deck near the safety eye.
    [36, 2, -50, clip_small],
    [47, -83, 85, clip_small], [48, -101, 90, clip_small],
    // Turret servo
    [2, -101.5, 0, clip_small], [23, -101.5, 0, clip_small],
    // Display
    [-48, -100, 90, clip_small]];

module motor_holes() {
    for (s = [-1, 1], x = [-1, 1], y = [-1, 1])
        translate([s * motor_x + x * 15.5, y * 15.5]) children();
}

module rollers() { for (s = [-1, 1]) translate([s * (motor_x - 3.7), -10.3]) children(); }

module deck() {
    // The safety eye is part of the plate, so the pull runs along the print lines
    lug = lug_path();
    outline = close_corners(union([body_outline()], [lug])[0]);
    difference() {
        union() {
            difference() {
                translate([0, 0, z_deck])
                    offset_sweep(outline, height = deck_t, top = os_chamfer(edge_chamfer));
                // Eye, chamfered at the rear
                translate(eye_pos) layer(z_deck - 1, z_front_deck + 1) circle(d = eye_d);
                translate([eye_pos.x, eye_pos.y, z_deck - eps])
                    cylinder(d1 = eye_d + 1.6, d2 = eye_d, h = 0.8);
                translate([0, drum_y]) layer(z_deck - 1, z_front_deck + 1) circle(d = window_d);
                // Motor pilot recess and shaft
                for (s = [-1, 1]) translate([s * motor_x, 0]) {
                    layer(z_deck - 1, z_deck + 2.2) circle(d = 22.4);
                    layer(z_deck - 1, z_front_deck + 1) circle(d = 14.2);
                }
                motor_holes() {
                    layer(z_deck - 1, z_front_deck + 1) circle(d = m3_clearance);
                    countersink(z_front_deck, m3_countersink, m3_clearance);
                }
            }
        }
        // Housing screws, countersunk from the room side
        for (p = posts) translate(p) {
            layer(z_deck - 1, z_front_deck + 1) circle(d = m3_clearance);
            countersink(z_front_deck, m3_countersink, m3_clearance);
        }
        // Idler rollers press the belt onto the pulley. Their M3 x 16 countersunk screws come
        // from behind, flush with the motor recess, the motor keeps them from falling out.
        rollers() {
            layer(z_deck - 1, z_front_deck + 1) circle(d = m3_clearance);
            layer(z_deck - 1, z_deck + 2.2) circle(d = 6.6);
            translate([0, 0, z_deck + 2.2 - eps]) cylinder(d1 = m3_countersink, d2 = m3_clearance, h = 1.5);
        }
        // Continuous-rotation servo, its flange rests on the rear face
        translate(servo_pos) {
            layer(z_deck - 1, z_front_deck + 1) rect2d([23.4, 12.8], [5.4, 0]);
            // M2 countersunk screws from the front, nuts at the rear
            for (x = [-8.5, 19.3]) translate([x, 0]) {
                layer(z_deck - 1, z_front_deck + 1) circle(d = m2_clearance);
                countersink(z_front_deck, m2_countersink, m2_clearance);
            }
        }
        // Lift tower, screwed on from behind, countersunk from the wall side
        for (p = tower_screws) translate(p) {
            layer(z_deck - 1, z_front_deck + 1) circle(d = m3_clearance);
            translate([0, 0, z_deck - eps]) cylinder(d1 = m3_countersink, d2 = m3_clearance, h = (m3_countersink - m3_clearance) / 2);
        }
        // Shaft for the lift servo cable, chamfered at the rear
        translate(lift_duct_pos) {
            layer(z_deck - 1, z_front_deck + 1) rect2d(lift_duct_size, r = 0.8);
            hull() {
                layer(z_deck - eps, z_deck) rect2d(lift_duct_size + [1.2, 1.2], r = 1.4);
                layer(z_deck, z_deck + 0.6) rect2d(lift_duct_size, r = 0.8);
            }
        }
        // Ventilation above the stepper drivers
        mirror_x() for (x = [12:6:30])
            layer(z_deck - 1, z_front_deck + 1) slot2d([x, -128], [x, -108], 3);
        // Passage for the four-pin display cable with JST plug, chamfered at the rear
        translate([-41, -86]) {
            layer(z_deck - 1, z_front_deck + 1) rect2d([14, 8], r = 2);
            hull() {
                layer(z_deck - eps, z_deck) rect2d([15.2, 9.2], r = 2.6);
                layer(z_deck, z_deck + 0.6) rect2d([14, 8], r = 2);
            }
        }
        // Magnets and locating holes for the cover
        for (p = cover_magnets) translate(p) layer(z_front_deck - magnet_depth, z_front_deck + 1) circle(d = magnet_hole);
        for (p = cover_pins) translate(p) layer(z_front_deck - 3, z_front_deck + 1) circle(d = 4.5);
    }
    for (c = clips) translate([c[0], c[1], z_deck]) rotate([180, 0, 0]) rotate(-c[2]) cable_clip(c[3]);
    cable_guard();
    // Lip that reaches over the step of the tray and hides the joint
    layer(z_deck - lap_h + lap_gap, z_deck + eps) difference() {
        polygon(tray_outline());
        offset(delta = -lap_t) polygon(tray_outline());
    }
}

// Keeps the lift servo cable off the drum where only 3.3 mm are left beside the motor
module cable_guard() {
    r = window_d / 2;
    translate([0, drum_y]) layer(z_deck - 11, z_deck + eps) difference() {
        intersection() {
            circle(r = r + guard_t);
            polygon([[0, 0], for (a = [-8:2:32]) 60 * [cos(a), sin(a)]]);
        }
        circle(r = r);
    }
}

// Tapered lug as a path: common hull of two circles
function lug_path() =
    let (p = concat(move([0, 34], circle(d = 42)), move(eye_pos, circle(d = 20))))
    pick_points(p, hull(p));
function pick_points(p, idx) = [for (i = idx) p[i]];

if (print_bed) rotate([180, 0, 0]) translate([0, 0, -z_front_deck]) deck();
else deck();
