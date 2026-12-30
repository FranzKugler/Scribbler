// Cover (ABS), 1x
// Hides turret, Geneva drive and lift servo, carries the display and the ballast nuts. Four magnet pairs hold it.
// Print: front plate down, no supports, wide brim against warping.
include <config.scad>
include <BOSL2/threading.scad>

/* [Dimensions] */
// Wall thickness
wall_t = 2;           // [1.6:0.1:2.4]
// Thickness of the front plate
front_t = 2.4;        // [2:0.1:3]
// Round opening for the pens
pen_hole_d = 74;     // [72:0.5:76]
// Display window, square
window = 28;         // [26:0.5:32]

/* [Output] */
print_bed = true;

z_front = cover_inner_z + front_t;
rail_y = display_w / 2 + 1.2;
module clamp_holes() {
    for (x = [-13, 13], s = [-1, 1]) translate([x, display_y + s * (rail_y + 2)]) children();
}

module foot() {
    // [x, distance from wall], starts at 45 degrees so it prints without supports
    polygon([[39.5, z_front_deck], [50.6, z_front_deck], [50.6, 49.5], [39.5, 38]]);
}

module cover() {
    outline = cover_outline();
    difference() {
        union() {
            difference() {
                translate([0, 0, z_front_deck])
                    offset_sweep(outline, height = z_front - z_front_deck, top = os_circle(r = 1.8), steps = 12);
                layer(z_front_deck - 1, cover_inner_z) offset(delta = -wall_t) polygon(outline);
            }
            // Rails and screw posts for the display
            layer(cover_inner_z - 3.4, cover_inner_z + 0.2) {
                for (s = [-1, 1]) rect2d([48, 2], [0, display_y + s * rail_y]);
                clamp_holes() circle(d = 6);
            }
            // Partition keeps the cable loop away from the Geneva driver
            difference() {
                layer(34, 92) rect2d([1.6, 31.5], [-33.6, -97.25]);
                // Opening for the display cable, rises at 45 degrees so that it prints without supports
                sideways(-36, -32) polygon([[cover_inner_z, display_y - 8], [79, display_y - 8],
                    [62, display_y + 9], [cover_inner_z, display_y + 9]]);
            }
            // Hidden studs for the ballast nuts
            for (p = ballast_pos) translate([p.x, p.y, cover_inner_z]) rotate([180, 0, 0]) ballast_stud();
            // Feet with magnet and locating pin
            mirror_x() { upward(-111.5, -93.5) foot(); upward(-6.5, 11.5) foot(); }
            for (p = cover_pins) translate([p.x, p.y, 0]) {
                translate([0, 0, 29.6]) cylinder(d1 = 2.8, d2 = 4, h = 0.6);
                layer(30.2 - eps, 33) circle(d = 4);
            }
            // Grip ridges
            mirror_x() upward(-104, -68) for (i = [0:2]) translate([0, 6 * i])
                polygon([[51.5, 66], [52, 66], [53.4, 67.4], [52, 68.8], [51.5, 68.8]]);
        }
        // Opening for the pens and display window, chamfered outside
        translate([0, drum_y]) {
            layer(cover_inner_z - 1, z_front + 1) circle(d = pen_hole_d);
            translate([0, 0, z_front - 0.8]) cylinder(d1 = pen_hole_d, d2 = pen_hole_d + 1.62, h = 0.81);
        }
        translate([0, display_y]) {
            layer(cover_inner_z - 1, z_front + 1) rect2d([window, window], r = 1);
            hull() {
                layer(z_front - 1.2, z_front - 1.2 + eps) rect2d([window, window], r = 1);
                layer(z_front, z_front + eps) rect2d([window + 2.4, window + 2.4], r = 2.2);
            }
        }
        // M2 cuts its own thread in the plastic
        clamp_holes() layer(86.9, 91.9) circle(d = 1.7);
        for (p = cover_magnets) translate(p) layer(z_front_deck - 1, z_front_deck + magnet_depth) circle(d = magnet_hole);
        // Notch over the foot of the lift tower and the safety eye
        upward(42, 50) rect2d([cover_notch.x, 12], [0, cover_notch.y - 6]);
        // Air outlet above the motor drivers
        mirror_x() for (x = [10, 17, 24]) upward(-116, -110) slot2d([x, 44], [x, 78], 3);
    }
}

translate([0, 0, print_bed ? z_front : 0]) rotate([print_bed ? 180 : 0, 0, 0]) cover();
