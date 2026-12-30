// Roller spacer (ABS), 2x
// Keeps the idler roller 2 mm in front of the deck and holds its screw until the cap is on.
// Print: wide side down, fine layers, no supports. Print a few spares.
include <config.scad>

/* [Dimensions] */
// Bore, the M3 screw cuts its own thread
bore = 2.8;           // [2.6:0.05:3.2]

module roller_spacer() {
    difference() {
        union() {
            layer(0, 1.4) circle(d = 8);
            // Touches only the inner ring of the bearing
            layer(1.4 - eps, 2) circle(d = 5.4);
        }
        layer(-1, 3) circle(d = bore);
    }
}

roller_spacer();
