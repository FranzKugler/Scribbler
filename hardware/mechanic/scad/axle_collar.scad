// Axle collar (ABS), 1x
// Clamps onto the front of the solid axle and retains the drum, with an M6 washer underneath.
// Slide the M3 square nut in from the front, the M3 x 6 set screw goes in radially.
// Print: side without the nut slot down.
include <config.scad>

/* [Dimensions] */
// Outer diameter, the sleeve tongues orbit from radius 10.2 outward
outer_d = 18;        // [17:0.1:18.6]
length = 9;           // [8.6:0.1:9]
// Slot for the square nut (5.5 x 1.8)
nut_w = 5.7;       // [5.6:0.05:6]
nut_slot_t = 2.1;       // [1.9:0.05:2.4]
// Hole in front of the nut, smaller = stiffer
grip_hole = 2.8;        // [2.6:0.05:3]

screw_h = 4.5;

module axle_collar() {
    difference() {
        cyl(d = outer_d, h = length, chamfer2 = 0.8, anchor = BOTTOM);
        translate([0, 0, -1]) cylinder(d = axle_d + 0.15, h = length + 2);
        layer(screw_h - nut_w / 2, length + 1) rect2d([nut_w, nut_slot_t], [0, 5.75]);
        translate([0, 0, screw_h]) rotate([-90, 0, 0]) {
            cylinder(d = 3.3, h = 6);
            // In front of the nut the set screw cuts its own thread, that locks it without glue
            cylinder(d = grip_hole, h = 12);
            translate([0, 0, outer_d / 2 - 0.6]) cylinder(d = 3.3, h = 3);
        }
    }
}

axle_collar();
