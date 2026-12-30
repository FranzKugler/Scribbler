// Test piece for the ballast thread (ABS), 1x
// Same stud on the same plate as in the cover. Print this before the cover.
// Two M12 nuts must turn on by hand down to the plate, the second locks the first.
// Too tight: lower ballast_d in config.scad by 0.1. Wobbles a lot: raise it by 0.1.
// Print: plate down, no supports, same settings as the cover.
include <config.scad>
include <BOSL2/threading.scad>

module ballast_test() {
    plate = 2.4;    // as front_t in cover.scad
    layer(0, plate) rect2d([28, 28], r = 2);
    translate([0, 0, plate]) ballast_stud();
}

ballast_test();
