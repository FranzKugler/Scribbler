// Pen sleeve with clamping seat (ABS), 6x
// Print: upright, thread down, small supports only under the tongue.
// The origin in x/y is the pen axis.
include <config.scad>
include <BOSL2/threading.scad>

/* [Dimensions] */
// Passage for the pen
bore_d = 12.4;   // [12.2:0.1:12.6]
// Radius of the front clamping cone
cone_r = 8.8;        // [8.6:0.05:9]
// Model the thread, off = plain neck for a fast preview
model_thread = true;

/* [Output] */
print_bed = true;

tongue_y = spring_r - pen_r;      // spring seat under the tongue

module neck() {
    if (model_thread) {
        // Metric trapezoid: 60 degree flanks, crest 0.52, root 0.33
        t = thread_depth / thread_pitch;
        k = 0.13; f = t * tan(30);
        thread_profile = [[-k - f, -t], [-k, 0], [k, 0], [k + f, -t]];
        layer(66, 67) circle(d = thread_d - 2 * thread_depth);
        translate([0, 0, 66]) rotate(180)
            generic_threaded_rod(d = thread_d, l = 8, pitch = thread_pitch, profile = thread_profile,
                                 bevel = false, blunt_start = false, anchor = BOTTOM);
    } else layer(66, 74) circle(d = thread_d);
}

module sleeve() {
    difference() {
        union() {
            layer(13.5, 65) circle(d = sleeve_d);
            // Key against rotation, ends before the crank arm
            layer(19, 48.5) rect2d([3, 3], [-sleeve_d / 2 - 0.1, 0]);
            // Flange with a tongue towards the axle, where the return spring pushes
            layer(62, 66) { circle(d = 25); slot2d([0, 0], [0, tongue_y], 8.6); }
            difference() {
                neck();
                // Relief so that the nut runs up to the flange
                layer(66, 67.8) ring(r1 = 9.9, r2 = 13, n = 180);
            }
        }
        layer(61, 64.7) translate([0, tongue_y]) circle(d = 6);
        // A cone at the rear and one at the front press the TPU insert inwards
        rotate_extrude() polygon([[0, 13], [bore_d / 2, 13], [bore_d / 2, 37], [7.3, 38.6],
                                  [7.3, 69], [cone_r, 74.1], [cone_r, 75], [0, 75]]);
        // Groove for the printed retaining ring
        layer(15.7, 17.65) ring(r1 = ring_groove_r, r2 = 12, n = 180);
    }
}

if (print_bed) rotate([180, 0, 0]) translate([0, 0, -74]) sleeve();
else sleeve();
