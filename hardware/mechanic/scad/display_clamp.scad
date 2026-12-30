// Display clamp (ABS), 2x
// Presses the long edges of the display board against the cover front, held by M2 x 6 screws.
// Print: flat side down.
include <config.scad>

/* [Output] */
print_bed = true;

span = display_w / 2 + 3.2;

// Origin on the rear face of the display board, the feet point forward
module display_clamp() {
    difference() {
        union() {
            layer(-2.7, -0.3) slot2d([0, -span], [0, span], 6);
            layer(-0.6, 0.6 + 3 - display_t) for (s = [-1, 1]) rect2d([6, 2], [0, s * (display_w / 2 - 1.2)]);
        }
        for (s = [-1, 1]) translate([0, s * span]) layer(-3, 1) circle(d = 2.3);
    }
}

translate([0, 0, print_bed ? 2.7 : 0]) display_clamp();
