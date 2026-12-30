// Pen insert (TPU 95A), one per pen
// Preset for 9.4 mm (Staedtler Lumocolor) and 9.5 mm pens, one version fits both.
// Four grip pads hold the pen lightly while the nut is loose, the nut then clamps it.
// Print: narrow end down, slowly, with a brim.
include <config.scad>

/* [Dimensions] */
// Pen diameter, the thickest pen it is meant for
pen_d = 9.5;        // [8:0.1:12]
// Clearance around the pen, except at the grip pads
clearance = 0.1;          // [0:0.05:0.5]
// How far each grip pad reaches into the pen, larger = holds tighter while loose
grip = 0.3;         // [0:0.05:0.6]
// Distance the nut compresses it
squeeze = 1.2;      // [0.5:0.1:1.5]

/* [Output] */
print_bed = true;

module pen_insert(d = pen_d) {
    r  = (d + clearance) / 2;
    pad = d / 2 - grip;
    relief = min(6.7, r + 1.45);    // leaves a wall of 1.45 mm behind the pads
    z1 = 74 + squeeze;
    difference() {
        // Cone at the front, chamfer at the rear. The outside is relieved behind the
        // pads, so that the wall bends there like a leaf spring
        rotate_extrude() polygon([[r, 38.8], [6.9, 38.8], [7.2, 39.2], [7.2, 54.5], [relief, 55.5],
                                  [relief, 68], [7.2, 69], [7.2 + (5 + squeeze) * 0.294, z1],
                                  [r + 0.5, z1], [r, z1 - 1],
                                  // Grip pads
                                  [r, 66], [pad, 63.5], [pad, 60.5], [r, 58]]);
        // Slits alternate from front and rear so that it can close
        layer(48, 80) { rect2d([1.2, 24]); rect2d([24, 1.2]); }
        layer(36, 54) rotate(45) { rect2d([1.2, 24]); rect2d([24, 1.2]); }
    }
}

translate([0, 0, print_bed ? -38.8 : 0]) pen_insert();
