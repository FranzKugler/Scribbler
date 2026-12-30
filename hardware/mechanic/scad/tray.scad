// Tray (ABS), 1x
// Carries the drum axle and rests on the wall with four PTFE glides.
// Print: floor down, no supports, wide brim against warping.
include <config.scad>

/* [Dimensions] */
// Floor thickness
floor_t = 3;          // [3:0.1:5]
// Wall thickness
wall_t = 2.6;         // [2:0.1:4]
// Opening for the active pen
pen_hole_d = 19;     // [17:0.5:22]
// Allowance of the axle bore, 0 = tight fit to be reamed
axle_play = 0;      // [0:0.05:0.2]
// Thickness of the shoulder between axle end and countersink
shoulder_z = 5.2;     // [5:0.05:6]

/* [Output] */
// On the print bed instead of the installed position
print_bed = true;


module board_holes() {
    for (x = [-1, 1], y = [-1, 1])
        translate(board_centre + [x * board_grid.x, y * board_grid.y] / 2) children();
}

module axle_socket() {
    // Revolved around the drum axle: [radius, distance from wall]
    rotate_extrude() polygon([[0, 1.5], [17, 1.5], [17, 4.5], [14, 7],
                              [9.6, 16.2], [7.6, 16.2], [7.6, 20.8], [0, 20.8]]);
}

module axle_bore() {
    // Blind hole down to the shoulder
    translate([0, 0, shoulder_z]) cylinder(d = axle_d + axle_play, h = 30);
    // Relief so that the drill does not touch the shoulder when reaming
    translate([0, 0, shoulder_z]) cylinder(d = axle_d + 0.5, h = 2);
    // Clearance hole for M4
    cylinder(d = axle_thread + 0.2, h = 6);
    // 90 degree countersink, the head sits below the wall face
    rotate_extrude() polygon([[0, -1], [4.85, -1], [4.85, 1.5], [2.1, 4.25], [0, 4.25]]);
}

module ribs() {
    difference() {
        translate([0, drum_y]) circle(d = 54);
        circle(d = 22);
        translate([0, drum_y]) circle(d = 20);
    }
    mirror_x() {
        slot2d([20, -28], [86, -28], 3);
        slot2d([16, -46], [62, -78], 3);
        slot2d([17, -10], [34, 18], 3);
    }
}

// Hall sensor cable. Up to the edge of the drum it lies in a groove, the pen tips
// pass 1 mm above the floor plate there. From then on clips hold it.
hall_path  = [[0, -44.5], [0, -57], [-15, -70]];
hall_w     = 5;       // clear width of the groove
hall_clips = [[-25, -76, 25, clip_small], [-45, -85, 48, clip_small], [-50, -105, 90, clip_small]];

// Path of the groove as a line of width w with a mitred bend
module hall_stroke(w) {
    polygon(concat(parallel_path(hall_path, w / 2), reverse(parallel_path(hall_path, -w / 2))));
}
// Parallel to an open polyline
function normal2d(a, b) = let (d = unit(b - a)) [-d.y, d.x];
function parallel_path(p, o) = [for (i = idx(p))
    i == 0 ? p[0] + o * normal2d(p[0], p[1]) :
    i == len(p) - 1 ? p[i] + o * normal2d(p[i - 1], p[i]) :
    let (a = normal2d(p[i - 1], p[i]), b = normal2d(p[i], p[i + 1]), m = unit(a + b))
    p[i] + o * m / (m * b)];

// Small lips on alternating sides keep the wires down in the groove, 45 degrees below
module hall_lips() {
    for (l = [[0, -48.5, -90, 1], [0, -53, -90, -1], [-6, -62.2, -139, 1], [-11, -66.53, -139, -1]])
        translate([l[0], l[1], 0]) rotate(l[2]) scale([1, l[3], 1])
            translate([-1.5, 0, 0]) rotate([90, 0, 90]) linear_extrude(3)
                polygon([[hall_w / 2 + 0.4, 5.1], [hall_w / 2, 5.5], [hall_w / 2 - 1.4, 6.9], [hall_w / 2 - 1.4, 7], [hall_w / 2 + 0.4, 7]]);
}

module tray() {
    outline = tray_outline();
    difference() {
        union() {
            difference() {
                union() {
                    layer(z_floor, z_floor + floor_t) polygon(outline);
                    layer(z_floor, z_deck) difference() {
                        polygon(outline);
                        offset(delta = -wall_t) polygon(outline);
                    }
                    for (p = posts) translate(p) layer(z_floor, z_deck) circle(d = 9);
                    // The upper two posts stand free, a cone stiffens them
                    mirror_x() translate([34, 18, z_floor + floor_t - eps]) cylinder(d1 = 16, d2 = 9, h = 8);
                    translate([0, drum_y]) axle_socket();
                }
                // Step for the lip of the deck
                layer(z_deck - lap_h, z_deck + 1) difference() {
                    offset(delta = 1) polygon(outline);
                    offset(delta = -lap_t - lap_gap) polygon(outline);
                }
                // M3 x 4 heat-set inserts
                for (p = posts) translate(p) layer(z_deck - 7, z_deck + 1) circle(d = m3_insert);
                translate([0, drum_y]) axle_bore();
            }
            // Reinforced floor and ribs carry the tilting moment to the screw posts.
            // No higher: the resting pen tips orbit 1 mm above.
            difference() {
                union() {
                    layer(z_floor, 7) ribs();
                    layer(z_floor, 7) hall_stroke(hall_w + 3);
                }
                layer(z_floor + floor_t, 8) hall_stroke(hall_w);
            }
            hall_lips();
            for (c = hall_clips) translate([c[0], c[1], z_floor + floor_t]) rotate(c[2]) cable_clip(c[3]);
            // Holder for the Hall sensor that detects every station and pen 1
            translate([0, 0, z_floor]) linear_extrude(14.3) rect2d([8, 5], [0, drum_y - magnet_r]);
            // Guides the three wires from the sensor straight down into the groove
            layer(z_floor, 12) mirror_x() rect2d([1.5, 2.6], [hall_w / 2 + 0.75, -45.7]);
            // Glides thicker than the floor get a pad inside, so that 1.2 mm of floor remains
            mirror_x() for (p = glide_pos) translate(p) layer(z_floor, z_floor + max(floor_t, glide_t - 0.3)) circle(d = glide_d + 3.4);
            // Board standoffs
            board_holes() layer(z_floor, board_z) circle(d = 6);
        }
        // Opening for the active pen
        layer(0, 30) circle(d = pen_hole_d);
        layer(14, 17) rect2d([4.4, 6], [0, drum_y - magnet_r]);
        // M2 cuts its own thread in the plastic
        board_holes() layer(board_z - 5.5, board_z + 1) circle(d = 1.7);
        // Recesses for the glides, they stand 1.5 mm proud whatever their thickness
        mirror_x() for (p = glide_pos) translate(p) layer(0, glide_t) circle(d = glide_d + 0.4);
        // USB-C in the middle, SD card to its left when seen from the front.
        // The slot is tall enough for a finger to push the card in to eject it.
        upward(-153, -149) {
            rect2d([13, 8.5], [0, 11.55], 2);
            rect2d([13, 11], [-14.5, 10.5], 2);
        }
        // Air below the two stepper drivers
        mirror_x() for (x = [17, 23, 29]) layer(0, 8) slot2d([x, -114], [x, -99], 3);
    }
}

translate([0, 0, print_bed ? -z_floor : 0]) tray();
