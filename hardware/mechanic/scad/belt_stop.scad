// Belt stop (ABS), 2x (the second one is only mounted turned around)
// Clamps onto the free belt end, meant to stop the belt if it skips on the pulley.
// Print: closed side down, no supports.
include <config.scad>

/* [Dimensions] */
// Height, at 22 mm eleven teeth engage
block_h = 22;         // [18:2:30]
// Wall with the clamp screws
wall = 7.2;           // [7:0.1:7.5]

/* [Output] */
print_bed = true;

module belt_stop() {
    centre = [(0.9 + wall - 6.5) / 2, 0];
    difference() {
        translate([centre.x, 0, -1.8])
            offset_sweep(rect([7.4 + wall, block_h], rounding = 3), height = 8.1,
                         top = os_chamfer(0.6));
        // Slot with GT2 tooth gaps, open at the rear for inserting the belt
        layer(-3, 3.3) {
            rect2d([1.65, block_h + 2], [0.075, 0]);
            teeth = floor(block_h / 4);
            for (i = [-teeth:teeth]) translate([-0.7, i * 2])
                rect([1.6, 1.35], rounding = [0, 0.4, 0.4, 0]);
        }
        // Two M3 x 8 cut their own thread and end at the back of the belt
        x_wall = centre.x + (7.4 + wall) / 2;
        for (y = [-6, 6]) sideways(x_wall - wall - 0.4, x_wall + 1) translate([1, y]) circle(d = 2.6);
    }
}

if (print_bed) rotate([180, 0, 0]) translate([0, 0, -6.3]) belt_stop();
else belt_stop();
