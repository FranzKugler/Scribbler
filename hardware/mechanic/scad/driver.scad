// Geneva driver (ABS), 1x
// Test print together with the drum first, the drive is only simulated.
// Print: crank arm down, small support under the hub.
include <config.scad>

// Dimensions of locking disc and relief are in config.scad

/* [Output] */
print_bed = true;

horn_z = 28 + horn_face;    // floor of the horn pocket, distance from the wall

module hub_2d() {
    // Flattened at the top, otherwise it does not pass the lower union nut
    difference() { circle(d = 25); rect2d([30, 6], [0, -13.5]); }
}

module driver() {
    difference() {
        union() {
            layer(horn_z - horn_pocket, 43.7) hub_2d();
            // Locking disc with rounded horns
            layer(43.7 - eps, 50.5 + eps) offset(r = 0.8) offset(delta = -0.8) difference() {
                // The taper keeps the horns from wedging when they release
                intersection() {
                    circle(r = disc_r);
                    translate([0, -disc_taper]) circle(r = disc_r);
                }
                translate([0, centre_dist]) circle(r = wheel_r + disc_relief);
            }
            // Crank arm runs in front of the wheel
            arm = union([circle(d = 25)], [arm_path()]);
            translate([0, 0, 50.5])
                offset_sweep(difference(arm, [move([0, -13.5], rect([30, 6]))])[0],
                             height = 4.5, top = os_circle(r = 1), steps = 10);
        }
        // Dowel pin 4 x 10, press in lightly and secure
        layer(49, 56) translate([0, crank_r]) circle(d = crank_pin_d);
        // Pocket for the short arms of the cross horn
        layer(horn_z - horn_pocket - 1, horn_z) { slot2d([-horn_hole_r - 0.2, 0], [horn_hole_r + 0.2, 0], horn_arm_w + horn_fit); circle(d = horn_hub_d + 0.4); }
        // The long arms fit snugly and carry the torque, cut through their second holes.
        // 0.3 mm deeper, because they are thicker than the short arms.
        layer(horn_z - horn_pocket - 1, horn_z + 0.3) horn_long_2d(9.3, 9.3);
        // Room for the hub, so that the horn rests on its arms
        layer(horn_z - eps, horn_z + horn_hub_h + 0.2) circle(d = horn_hub_d + 0.4);
        // Room for the raised part along the long arms
        layer(horn_z - eps, horn_z + horn_hub_h + 0.2) horn_long_2d(horn_hub_l / 2 + 0.3, horn_hub_l / 2 + 0.3);
        // Two 1.7 x 6 self-tapping screws hold the horn, the pocket carries the torque
        for (s = [-1, 1]) layer(horn_z - eps, horn_z + 5) translate([s * horn_hole_r, 0]) circle(d = horn_pilot);
        // Centre screw of the servo, 1.8 x 5. Open all the way, so that its head sits on the horn
        layer(horn_z - horn_pocket - 1, 56) circle(d = horn_bore);
    }
}

function arm_path() = move([0, crank_r / 2], rect([8, crank_r + 8], rounding = 4 - eps));

if (print_bed) rotate([180, 0, 0]) translate([0, 0, -55]) driver();
else driver();
