// Lift tower (ABS), 1x
// Holds the lift servo above the active pen, its foot doubles the safety eye.
// Print: foot down.
include <config.scad>

/* [Dimensions] */
// Height of the lever axis
lever_axis_y = 32;         // [31:0.5:34]
// Distance of the lever axis from the wall
lever_axis_z = 75.5;       // [74:0.5:77]

/* [Output] */
print_bed = true;

foot_t = 6;
roof_end = 65;      // front end of the roof above the lever, distance from the wall
duct_wall = 1.6;    // wall of the cable shaft
duct_end  = 50;     // top of the cable shaft, distance from the wall

module tower() {
    difference() {
        union() {
            layer(z_front_deck, z_front_deck + foot_t) {
                rect2d([44, 24], [1, 30.5], 4);
                slot2d([0, 34], eye_pos, 34, 19);
            }
            // Fills the notch in the top wall of the cover left and right of the foot
            layer(z_front_deck, cover_notch.y - 0.3) rect2d([cover_notch.x - 0.8, 2.8], [0, 45.6]);  // no deeper, that would weaken the foot
            // Shaft for the servo cable, right beside the tower and down through the deck
            layer(z_front_deck, duct_end) rect2d(lift_duct_size + 2 * [duct_wall, duct_wall], lift_duct_pos, 1.6);
            // Cheek that carries the lift servo
            layer(z_front_deck, 89) rect2d([4, 21.5], [11.5, 31.75]);
            // Roof stiffens the cheek and tapers off. It ends early above the lever,
            // so that the lever can swing up to 90 degrees to take the drum off.
            upward(39.5, 42.5) polygon([[-14, 34], [11, 34], [11, 80], [5.4, 80], [5.4, roof_end], [-14 + (roof_end - 34) * 19 / 46, roof_end]]);
            upward(29, 31.6) polygon([[13, 34], [23, 34], [13, 52]]);
        }
        // Safety eye, rounded at the front so that the cord does not chafe
        translate(eye_pos) {
            layer(z_front_deck - 1, z_front_deck + foot_t + 1) circle(d = eye_d);
            translate([0, 0, z_front_deck + foot_t]) eye_rounding(eye_d / 2, 1.5);
        }
        sideways(9, 14) rect2d([23.4, 12.8], [lever_axis_z - 5.4, lever_axis_y]);
        for (z = [lever_axis_z + 8.5, lever_axis_z - 19.3])
            // M2 countersunk screws from the lever side, nuts behind the servo flange
            translate([9.5, lever_axis_y, z]) rotate([0, -90, 0]) {
                translate([0, 0, -5]) cylinder(d = m2_clearance, h = 6);
                countersink(0, m2_countersink, m2_clearance);
            }
        // M3 x 4 heat-set inserts, screwed from the rear of the deck
        for (p = tower_screws) translate(p) layer(z_front_deck - 1, z_front_deck + 5.4) circle(d = m3_insert);
        layer(z_front_deck - 1, duct_end + 1) rect2d(lift_duct_size, lift_duct_pos, 0.8);
        // Funnel at the top so that the cable does not chafe
        hull() {
            layer(duct_end - 0.8, duct_end - 0.8 + eps) rect2d(lift_duct_size, lift_duct_pos, 0.8);
            layer(duct_end, duct_end + eps) rect2d(lift_duct_size + [1.6, 1.6], lift_duct_pos, 1.6);
        }
    }
}

module eye_rounding(r, f) {
    rotate_extrude() difference() {
        translate([0, -f]) square([r + f, f + 1]);
        translate([r + f, -f]) circle(r = f);
    }
}

translate([0, 0, print_bed ? -z_front_deck : 0]) tower();
