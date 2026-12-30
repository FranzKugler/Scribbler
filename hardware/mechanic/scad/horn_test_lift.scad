// Test piece for the horn of the lift servo (ABS), 1x
// Same pocket and pilot holes as the lever. Printed, the horn fits.
// The horn goes in uncut, the long arms stick out at both ends.
// The arm with 7 holes belongs on the side marked with the 7 and must fit without
// force and without noticeable play. The arm with 6 holes has more room.
// Print: pocket up, no supports, same settings as the lever.
include <config.scad>

module horn_test_lift() {
    top = 7.7;
    difference() {
        layer(0, top) rect2d([24, 24], r = 2);
        // Short arms, 2.5 mm deep
        layer(top - horn_pocket, 9) {
            tip = lift_tip - lift_arm_w / 2 + 0.1;
            slot2d([-tip, 0], [tip, 0], lift_arm_w + horn_fit);
            circle(d = lift_hub_d + 0.4);
        }
        // Long arms, open at the ends
        layer(top - horn_pocket, 9) {
            horn_long_2d(0, 13, lift_long_w, lift_long_w3);
            rect2d([lift_long_w + 0.9, 13], [0, 6.5]);
        }
        // Raised ring of the horn
        layer(top - horn_pocket - lift_hub_h - 0.2, 9) circle(d = lift_hub_d + 0.4);
        // Pilot holes, 5 mm deep as in the lever
        layer(top - horn_pocket - 5, 9) {
            for (s = [-1, 1]) translate([s * lift_hole_r, 0]) circle(d = horn_pilot);
            translate([0, -lift_long_hole_r]) circle(d = horn_pilot);
        }
        // Bore for the centre screw of the servo
        layer(-1, 9) circle(d = lift_bore);
        // Marks the side for the arm with 7 holes
        layer(top - 0.6, 9) translate([7.5, -8]) text("7", size = 5, halign = "center", valign = "center");
    }
}

horn_test_lift();
