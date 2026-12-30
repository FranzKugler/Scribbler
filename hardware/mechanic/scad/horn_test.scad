// Test piece for the horn of the turret servo (ABS), 1x
// Same pocket and pilot holes as the driver. Printed, the horn fits.
// The lift servo has a different horn, see horn_test_lift.scad.
// Print: pocket up, no supports, same settings as the driver.
include <config.scad>

module horn_test() {
    difference() {
        layer(0, 7.7) rect2d([24, 28], r = 2);
        // Floor for the short arms, 2.5 mm deep
        layer(7.7 - horn_pocket, 9) {
            slot2d([-horn_hole_r - 0.2, 0], [horn_hole_r + 0.2, 0], horn_arm_w + horn_fit);
            circle(d = horn_hub_d + 0.4);
        }
        layer(7.4 - horn_pocket, 9) horn_long_2d(11.9, 11.9);
        layer(7.5 - horn_pocket - horn_hub_h, 9) {
            circle(d = horn_hub_d + 0.4);
            // Raised part along the long arms
            horn_long_2d(horn_hub_l / 2 + 0.3, horn_hub_l / 2 + 0.3);
        }
        for (s = [-1, 1]) translate([s * horn_hole_r, 0]) layer(2.7 - horn_pocket, 9) circle(d = horn_pilot);
        // Bore for the centre screw of the servo
        layer(-1, 9) circle(d = horn_bore);
    }
}

horn_test();
