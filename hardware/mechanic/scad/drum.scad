// Pen drum with Geneva wheel (ABS), 1x
// Test print together with the driver first, the drive is only simulated.
// Print: Geneva wheel down, no supports in the bores.
// Two colours: export once with colour_part = "drum" and once with "numbers", load both STLs
// as one object with two bodies. The numbers are in the first layers on the bed.
include <config.scad>

/* [Dimensions] */
// Slots and locking arcs are in config.scad, the driver has to match
// Guide bore of the sleeves
guide_d = 17.35;   // [17.2:0.05:17.6]
// Allowance at the bushing seat, light press fit
press = 0.05;         // [0:0.01:0.15]
// Depth of the station numbers, three layers of 0.2 mm so that black does not show through red
number_depth = 0.6;   // [0.2:0.1:1]

/* [Output] */
print_bed = true;
colour_part = "both";  // [both, drum, numbers]

z_wheel  = 44.5;        // lower face of the Geneva wheel
z_end = 50;
bush_barrel = bush_len - bush_flange;

module six_times() { for (i = [0:pens - 1]) rotate(i * 360 / pens) children(); }

// Guide with a keyway so that the sleeve cannot rotate
module guide() {
    translate([0, pen_r]) circle(d = guide_d);
    rect2d([3.6, 3.4], [-guide_d / 2 - 0.1, pen_r]);
}

module pin_slot() { slot2d([centre_dist / 2 - slot_extra, 0], [centre_dist, 0], slot_w); }

module geneva_wheel() {
    c = centre_dist;
    difference() {
        circle(r = wheel_r - 0.4);
        six_times() {
            pin_slot();
            // Funnel at the slot mouth catches the pin even with some play
            polygon([[c * 0.809, -slot_w / 2], [c * 0.87, -slot_w / 2 - funnel],
                     [c * 0.87, slot_w / 2 + funnel], [c * 0.809, slot_w / 2]]);
            // Locking arc
            translate([0, c]) circle(r = lock_r);
            // Lead-in pulls the drum back into the locked position if it overruns
            translate([0, c + 2]) circle(r = lock_r + 1.2);
            polygon([[-13.6, c - 6.5], [13.6, c - 6.5], [9.6, c - 9.3], [-9.6, c - 9.3]]);
            guide();
        }
    }
}

module drum_body() {
    difference() {
        union() {
            six_times() {
                translate([0, pen_r]) circle(d = 21);
                rect2d([4, 7], [-10.6, pen_r], 1);
                rect2d([2.4, 11], [0, 16]);
                translate([0, spring_r]) circle(d = 9.6);
            }
            ring(r1 = pen_r - 1.2, r2 = pen_r + 1.2, n = 180);
            circle(d = 23);
            translate([0, -magnet_r]) circle(d = 9.4);
        }
        six_times() guide();
    }
}

module numbers() {
    for (i = [1:pens]) rotate(-30 - (i - 1) * 60) {
        // Close to the axle, further out the union nuts hide them
        translate([0.6, 11]) text(str(i), size = 5, font = "Liberation Sans:style=Bold",
                                halign = "center", valign = "baseline");
        // The triangle points to the matching pen
        polygon([[-2.2, 12], [-2.2, 15], [-4, 13.5]]);
    }
}

module drum() {
    difference() {
        union() {
            layer(z_wheel, z_end) geneva_wheel();
            layer(18, 45) drum_body();
        }
        // Clear the path of the pin tip (lower edge at z = 45) in the drum body
        if (pin_tip_gap > 0) layer(45 - pin_tip_gap, 46) six_times() pin_slot();
        layer(17, 51) circle(d = bush_id + 1);
        // Recess that receives the axle socket
        layer(17, 25) circle(d = 16.8);
        // Press fits for two flanged bushings, flanges outwards
        layer(24.5, 25 + bush_barrel + 0.5) circle(d = bush_od + press);
        layer(z_end - bush_barrel - 0.5, 51) circle(d = bush_od + press);
        // Pockets guide the return springs against buckling, 1.1 mm of floor remains above the magnets
        layer(18 + magnet_depth + 1.1, 51) six_times() translate([0, spring_r]) circle(d = 6.2);
        // Six 6 x 3 mm magnets, one per station. The one at the dot is reversed and marks pen 1.
        layer(17, 18 + magnet_depth) six_times() translate([0, -magnet_r]) circle(d = magnet_hole);
        layer(17, 18.6) translate([0, -9.6]) circle(d = 1.2);
        layer(z_end - number_depth, 51) numbers();
    }
}

// Fills the recessed numbers flush
module drum_numbers() { layer(z_end - number_depth, z_end) numbers(); }

module drum_parts() {
    if (colour_part != "numbers") color("#232527") drum();
    if (colour_part != "drum") color("Red") drum_numbers();
}

if (print_bed) rotate([180, 0, 0]) translate([0, 0, -z_end]) drum_parts();
else drum_parts();
