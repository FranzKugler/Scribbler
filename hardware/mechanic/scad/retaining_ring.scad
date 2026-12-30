// Retaining ring (ABS or PETG), 6x plus a few spares
// Holds the pen sleeve in the drum at the rear, replaces DIN 471 17 x 1.
// Wide open: pushed into the groove from the side, each arm only bends about 0.8 mm.
// Print: flat, with enough perimeters instead of infill.
include <config.scad>

/* [Dimensions] */
// Inner radius, slightly larger than the groove bottom
inner_r = 7.7;        // [7.6:0.05:7.9]
outer_r = 10.5;      // [10:0.1:10.6]
// Mouth angle, larger is easier to push on
mouth = 130;           // [110:1:140]
thickness = 1.8;          // [1.6:0.05:1.85]

module retaining_ring() {
    mid_r = (inner_r + outer_r) / 2;
    linear_extrude(thickness) {
        difference() {
            ring(r1 = inner_r, r2 = outer_r, n = 180);
            polygon([[0, 0], 24 * [-sin(mouth / 2), -cos(mouth / 2)], [-24, -24], [24, -24],
                     24 * [sin(mouth / 2), -cos(mouth / 2)]]);
        }
        // Round ends slide over the groove bottom
        for (s = [-1, 1]) translate(mid_r * [s * sin(mouth / 2), -cos(mouth / 2)])
            circle(d = outer_r - inner_r);
    }
}

retaining_ring();
