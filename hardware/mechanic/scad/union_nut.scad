// Union nut with station number (ABS, two colours), 6x: one for each number from 1 to 6
// Print: closed side down, no supports.
// Two colours: export once with colour_part = "nut" and once with "numbers", load both STLs
// as one object with two bodies. The numbers are in the first layers on the bed.
include <config.scad>
include <BOSL2/threading.scad>

/* [Dimensions] */
// Outer diameter, the neighbour sits 28 mm away
outer_d = 26;        // [25:0.1:26.4]
// Thread clearance on the diameter
clearance = 0.8;          // [0.4:0.05:0.9]
// Model the thread, off = plain core bore
model_thread = true;

// Station number, matches the number on the drum
number = 1;               // [1:1:6]
// How often the number appears around the pen
number_count = 6;         // [4:1:6]
// Height of the digits
number_size = 4.6;        // [3.5:0.1:5]
// Depth of the numbers, three layers of 0.2 mm
number_depth = 0.6;       // [0.2:0.1:1]

/* [Output] */
print_bed = true;
colour_part = "both";     // [both, nut, numbers]

core_d = thread_d - 2 * thread_depth + clearance;
nut_thread_depth  = 1.25;                    // thread depth of the nut

module nut_thread() {
    t = nut_thread_depth / thread_pitch;
    k = 0.0625; f = t * tan(30);
    thread_profile = [[-k - f, -t], [-k, 0], [k, 0], [k + f, -t]];
    // Starts three turns lower so that the thread ends lie outside the nut
    translate([0, 0, 62]) rotate(171) intersection() {
        generic_threaded_rod(d = core_d + 2 * nut_thread_depth, l = 14, pitch = thread_pitch, profile = thread_profile,
                             bevel = false, blunt_start = false, anchor = BOTTOM);
        cylinder(d = 40, h = 10.8 + eps);
    }
}

module union_nut() {
    difference() {
        translate([0, 0, 66.1]) cyl(d = outer_d, h = 9.9, chamfer2 = 0.6, anchor = BOTTOM);
        layer(65, 74.1) circle(d = core_d);
        // Relief at the bottom
        layer(72.8, 74.1) circle(d = 22.5 + clearance);
        if (model_thread) nut_thread();
        // The pen passes through at the front
        layer(65, 77) circle(d = 12.6);
        // Finger flutes
        for (a = [0:22.5:359]) rotate(a) translate([0, outer_d / 2 + 2.1])
            layer(65, 77) circle(d = 5);
    }
}

// Digits in a ring, upright towards the outside
module number_ring(n) {
    for (i = [0:number_count - 1]) rotate(i * 360 / number_count) translate([0, 7.1])
        text(str(n), size = number_size, font = "Liberation Sans:style=Bold", halign = "center", valign = "baseline");
}

module numbered_nut(n = number) {
    difference() {
        union_nut();
        layer(76 - number_depth, 77) number_ring(n);
    }
}

// Fills the recessed numbers flush
module nut_numbers(n = number) { layer(76 - number_depth, 76) number_ring(n); }

module nut_parts() {
    if (colour_part != "numbers") color("#232527") numbered_nut();
    if (colour_part != "nut") color("Red") nut_numbers();
}

if (print_bed) rotate([180, 0, 0]) translate([0, 0, -76]) nut_parts();
else nut_parts();
