// Lift lever (ABS), 1x
// Pushes the active sleeve 8 mm towards the wall, the blade flexes.
// Print: lay flat so that the blade flexes along the print lines.
// The origin is the lever axis, which runs along x.
include <config.scad>

/* [Dimensions] */
// Lever length
reach = 22.6;    // [22:0.1:23]
// Thickness of the flexing blade
blade_t = 1.8;        // [1.2:0.1:2]

/* [Output] */
print_bed = true;

horn_x = 13.5 - lift_face;    // floor of the horn pocket

module lever() {
    // 2D sketches: (distance from the axis away from the wall, height)
    difference() {
        union() {
            sideways(-15.4, 4.6) {
                circle(d = 13);
                rect2d([blade_t, 24], [8.5, -7]);
                slot2d([3, 4], [7.9, 3.7], 3);
                slot2d([7.7, -18.6], [0, -reach], 3);
            }
            // Walls around the horn: short arm towards the wall, long arm down
            sideways(-15.4, horn_x + horn_pocket) {
                slot2d([0, 0], [-8, 0], 9);
                rect2d([10.6, 20.1], [0, -3.55], 2);
            }
            // Round nose touches the sleeve head above the pen
            sideways(-15.4, 7) translate([0, -reach]) circle(d = 5);
        }
        // Pocket for one short arm of the horn of the lift servo
        sideways(horn_x, 5) { slot2d([0, 0], [lift_arm_w / 2 - lift_tip - 0.1, 0], lift_arm_w + horn_fit); circle(d = lift_hub_d + 0.4); }
        // The arm with 7 holes fits snugly and carries the torque, cut through its fourth hole
        sideways(horn_x, 5) {
            horn_long_2d(0, 11.9, lift_long_w, lift_long_w3);
            // The other two arms are cut off through their innermost holes, up to 5 mm from the centre
            rect2d([lift_long_w + 0.9, 5.2], [0, 2.6]);
            rect2d([5, lift_arm_w + 0.5], [2.5, 0]);
        }
        // Room for the raised ring, so that the horn rests on its arms
        sideways(horn_x - lift_hub_h - 0.2, horn_x + eps) circle(d = lift_hub_d + 0.4);
        // Room for the round tower of the servo around its shaft
        sideways(horn_x + horn_pocket, 5) { circle(d = 13.6); }
        // Two 1.7 x 6 self-tapping screws hold the horn, the pocket carries the torque
        sideways(horn_x - 5, horn_x + eps) for (p = [[-lift_hole_r, 0], [0, -lift_long_hole_r]])
            translate(p) circle(d = horn_pilot);
        // Centre screw of the servo, M2.5. Open all the way, so that its head sits on the horn
        sideways(-17, 5) circle(d = lift_bore);
    }
}

if (print_bed) translate([0, 0, 15.4]) rotate([0, -90, 0]) lever();
else lever();
