// Roller cap M3 (ABS), 2x
// Screws onto the end of the idler roller screw and holds the bearing.
// An M3 x 4 heat-set insert melted into the cap is the nut. Behind it the M3 x 16 screw
// cuts into the plastic, that locks the cap without glue.
// Print: closed side with the hex socket down on the same bed as the deck, no supports.
include <config.scad>

/* [Dimensions] */
// Hex socket across the flats, for a 2.5 mm key. 0 = plain cap
key = 2.6;            // [0:0.1:2.8]
// Hole behind the insert, smaller = stiffer
grip_hole = 2.8;      // [2.6:0.05:3]

/* [Output] */
print_bed = true;

cap_top = 11.8;       // above the bearing

// z = 0 is the front of the bearing. The narrow collar and the insert touch only
// the inner ring. The rest starts 0.4 mm above the bearing and stays 0.5 mm clear
// of the pulley collar, so it touches nothing that turns.
module roller_cap() {
    difference() {
        union() {
            layer(0, 0.4 + eps) circle(d = 5.4);
            layer(0.4, cap_top - 0.8) circle(d = 7.8);
            translate([0, 0, cap_top - 0.8 - eps]) cylinder(d1 = 7.8, d2 = 6.2, h = 0.8 + eps);
        }
        // 4 mm for the insert, 1 mm for displaced plastic
        translate([0, 0, -1]) cylinder(d = m3_insert, h = 6);
        // The last 3.2 mm of the screw grip here, 0.8 mm stay free behind it
        layer(4.8, 9) circle(d = grip_hole);
        if (key > 0) layer(cap_top - 2, cap_top + 1) hexagon(id = key);
    }
}

if (print_bed) rotate([180, 0, 0]) translate([0, 0, -cap_top]) roller_cap();
else roller_cap();
