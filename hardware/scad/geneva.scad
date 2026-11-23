/**
 * geneva
 * The index drive: an external Geneva wheel and the crank that turns it, both
 * parametric in the slot count.
 *
 * The wheel sits at the origin, the crank at [a, 0]. The crank angle th is
 * measured so that the pin stands at [a + r*cos(th), r*sin(th)] - that is, the
 * pin points away from the wheel at th = 0 and straight at it at th = 180.
 * Engagement runs from 180 - half_engage to 180 + half_engage.
 *
 * The locking disc is not cut to a formula. It is the full disc minus the
 * wheel's own shape swept through the whole engagement, so the relief is
 * correct by construction for any slot count - which matters here, because the
 * usual textbook relief is drawn for a wheel whose hub is much smaller than
 * this one's.
 *
 * What it is not: a model of a finished part. There are no screw bosses, no
 * hub clamp and no chamfers - those belong to the printed parts, once the
 * collision model in scribbler_geometry.scad is clean.
 *
 * @author   Franz Kugler / franz _AT_ franz _MINUS_ kugler _DOT_ de
 * @version  1.0
 * @created  22.11.2026
 * @updated  22.11.2026
 */

include <scribbler_config.scad>

GEN_STEPS = 24;           // samples of the engagement used to cut the relief
$fa = 2; $fs = 0.4;

// Half the crank rotation during which the pin is inside a slot.
function gen_half_engage(n = GEN_N) = 90 - 180 / n;

// Where the wheel stands for a given crank angle: 0 before the pin enters,
// 360/n after it has left, interpolated in between. This is the real motion,
// not an easing curve.
function gen_wheel_angle(th, n = GEN_N, a = GEN_A, r = GEN_CRANK) =
    let(t  = ((th % 360) + 360) % 360,
        he = gen_half_engage(n),
        s  = 180 / n)
    (t < 180 - he) ? 0 :
    (t > 180 + he) ? 360 / n :
    s - atan2(r * sin(t), a + r * cos(t));

// The crank turns k full times; the wheel follows and keeps what it gained.
function gen_total_angle(crank_deg, n = GEN_N) =
    let(turns = floor(crank_deg / 360))
    turns * 360 / n + gen_wheel_angle(crank_deg - turns * 360, n);

// ---------------------------------------------------------------- wheel ----

// Slots sit between the locking pockets: with the crank at angle 0 the wheel
// rests with a pocket facing it and a slot either side.
function gen_slot_angles(n = GEN_N) = [for (i = [0 : n - 1]) 180 / n + i * 360 / n];
function gen_pocket_angles(n = GEN_N) = [for (i = [0 : n - 1]) i * 360 / n];

module gen_wheel_2d(n = GEN_N, R = GEN_R, a = GEN_A, pin = GEN_PIN_D,
                    lock = GEN_LOCK_R, cl = GEN_CL) {
    difference() {
        circle(r = R);
        // the slots: radial, open at the rim, bottomed where the pin turns round
        for (ang = gen_slot_angles(n))
            rotate(ang) translate([0, a - R])
                hull() {
                    circle(d = pin + 2 * cl);
                    translate([0, R * 1.4]) circle(d = pin + 2 * cl);
                }
        // the pockets the locking disc rides in while the wheel stands still
        for (ang = gen_pocket_angles(n))
            rotate(ang) translate([0, a]) circle(r = lock + cl);
    }
}

module gen_wheel(n = GEN_N, R = GEN_R, a = GEN_A, w = GEN_W, bore = 0) {
    difference() {
        linear_extrude(height = w) gen_wheel_2d(n = n, R = R, a = a);
        if (bore > 0) translate([0, 0, -1]) cylinder(d = bore, h = w + 2);
    }
}

// ---------------------------------------------------------------- crank ----

// The relief: the wheel, grown by the clearance, seen from the crank's own
// frame at every sampled moment of the engagement.
module gen_crank_relief(n = GEN_N, R = GEN_R, a = GEN_A, r = GEN_CRANK, cl = GEN_CL) {
    he = gen_half_engage(n) + 4;      // a little before and after, for luck
    for (i = [0 : GEN_STEPS]) {
        th = 180 - he + 2 * he * i / GEN_STEPS;
        b  = gen_wheel_angle(th, n, a, r);
        rotate(-th) translate([-a, 0]) rotate(b)
            offset(r = cl) gen_wheel_2d(n = n, R = R, a = a);
    }
}

// The driver has two levels, and that is not decoration: the arm that carries
// the pin has to pass the wheel, and it is far wider than a slot. So the arm
// lies in its own plane behind the wheel and only the pin stands up into the
// wheel's plane, while the locking boss - the part that actually holds the
// wheel - is the one in the wheel's plane and the one that needs the relief.
//
// Built with the wheel's plane at z = 0 .. w, the arm behind it.
module gen_crank_base_2d(r = GEN_CRANK, lock = GEN_LOCK_R, pin = GEN_PIN_D, rim = GEN_RIM) {
    hull() {
        circle(r = lock);
        translate([r, 0]) circle(r = pin / 2 + rim);
    }
}

module gen_crank_boss_2d(n = GEN_N, R = GEN_R, a = GEN_A, r = GEN_CRANK,
                         lock = GEN_LOCK_R) {
    difference() {
        circle(r = lock);
        gen_crank_relief(n = n, R = R, a = a, r = r);
    }
}

module gen_crank(n = GEN_N, R = GEN_R, a = GEN_A, r = GEN_CRANK, w = GEN_W,
                 lock = GEN_LOCK_R, pin = GEN_PIN_D, gap = 0.5, bore = 0) {
    difference() {
        union() {
            translate([0, 0, -w - gap]) linear_extrude(height = w)
                gen_crank_base_2d(r = r, lock = lock, pin = pin);
            linear_extrude(height = w)
                gen_crank_boss_2d(n = n, R = R, a = a, r = r, lock = lock);
            translate([r, 0, -w - gap]) cylinder(d = pin, h = 2 * w + gap);
        }
        if (bore > 0) translate([0, 0, -2 * w - gap - 1])
            cylinder(d = bore, h = 3 * w + gap + 2);
    }
}

// The circle the crank assembly sweeps - this is the body the clearance check
// in scribbler_config.scad sizes, so it is drawn from the same numbers.
module gen_crank_envelope(r = GEN_CRANK, pin = GEN_PIN_D, rim = GEN_RIM,
                          lock = GEN_LOCK_R, w = GEN_W) {
    cylinder(r = max(lock, r + pin / 2 + rim), h = w);
}

// --------------------------------------------------------------- preview ---
//
// Print the test pair before anything else is built:
//   PowerShell:  openscad -o wheel.stl --export-format binstl -D PART=\"wheel\" geneva.scad
//   Git Bash:    openscad -o wheel.stl --export-format binstl -D PART='"wheel"' geneva.scad
// PART = "pair" shows both in mesh, animated with $t.
PART = "pair";

module geneva_pair(crank_deg) {
    rotate([0, 0, gen_total_angle(crank_deg)])
        gen_wheel(bore = MAST_OD + 0.4);
    translate([GEN_A, 0, 0]) rotate([0, 0, crank_deg])
        gen_crank(bore = 3.2);
}

if (PART == "wheel") gen_wheel(bore = MAST_OD + 0.4);
else if (PART == "crank") gen_crank(bore = 3.2);
else if (PART == "pair") geneva_pair(360 * 2 * $t);
