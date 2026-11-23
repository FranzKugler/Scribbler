/**
 * mounts
 * The small printed parts that are not part of the magazine, the core or the
 * plunger: the collar that clamps to each pen, and the bracket that holds one
 * of the three rollers against the rear disc's rim.
 *
 * What it is not: the shell. The roller bracket's foot is drawn as a flat with
 * two M3 holes on a stated plane, which is the interface the shell has to
 * provide; it is not a guess at what the shell looks like.
 *
 * @author   Franz Kugler / franz _AT_ franz _MINUS_ kugler _DOT_ de
 * @version  1.2
 * @created  22.11.2026
 * @updated  23.11.2026
 */

include <scribbler_config.scad>

$fa = 2; $fs = 0.4;

M3      = 3.2;
GRUB    = GRUB_D;       // from the config, so the check and the part agree

// ------------------------------------------------------------- collar -----
//
// Clamped on the pen with a grub screw, behind the rear disc. It sets how far
// the tip stands out, which is how a 90 and a 130 mm pen end up level; it
// carries the return spring's seat; it is what the plunger pushes; and it
// stays on the pen when the pen is pulled out backwards, so changing a pen
// re-sets nothing.
//
// Local frame, which is also the print orientation: bore on +z, z = 0 the
// FRONT face (the spring's side). +x is radially outward in the bot, +y is
// tangential, and the part is drawn LOCKED - the two notches on +-x stand
// radially, so the drum's two shoes bear on solid rim at +-y.
//
// There is no grub-screw boss any more. It used to stand 15,5 mm off the pen
// tangentially, which is exactly where the bayonet's posts have to be; 7 mm
// of wall round a ⌀10 bore taps M3 without one, and the collar's swept ring
// comes in from r 44,3 to its own ⌀24.
//
// The slit and its screw sit at 45 deg, so that neither shoe ever bears on a
// split face and the screw's two ends come out clear of both notches.

module pen_collar_part(od = COLLAR_OD, id = COLLAR_ID, w = COLLAR_W) {
    difference() {
        cylinder(d = od, h = w);
        translate([0, 0, -1]) cylinder(d = id, h = w + 2);
        rotate([0, 0, 45]) {
            // the slit, from the bore out through the rim
            translate([-0.7, 0, -1]) cube([1.4, od, w + 2]);
            // the screw, across the slit
            translate([-10, COLLAR_SCREW_R, w / 2]) rotate([0, 90, 0])
                cylinder(d = GRUB, h = 20);
        }
        // the return spring's seat: a counterbore that keeps the spring from
        // walking off the face. Wall left outside it is 1,4 mm.
        translate([0, 0, -0.01]) cylinder(d = RET_DE + 0.8, h = RET_LIP);
        // the two bayonet notches: what lets the collar past the drum's shoes
        // on the way in, and what a quarter turn takes away again
        for (k = [0 : BAY_N - 1]) rotate([0, 0, k * 360 / BAY_N])
            translate([BAY_HOOK - BAY_CL, -BAY_NOTCH_W / 2, -1])
                cube([od, BAY_NOTCH_W, w + 2]);
    }
}

// ---------------------------------------------------------- guide ring ----
//
// Two per pen, inside the sleeve, and what actually slides. The collar is the
// other half of the same idea: between them the machine never touches the pen
// itself, only an adapter set that varies with the pen and never with the
// machine. See the note in scribbler_config.scad.
//
// Turned, not printed, and bonded on - at ⌀10 there is no room for a screw,
// and this is set once per pen like the collar's protrusion. POM or PTFE.
// The chamfers matter: a square edge on a 6 mm ring in a printed bore finds
// every ridge in it.
//
// Local frame: bore on +z, z = 0 the end nearer the pen's tip.

module pen_guide_ring(od = RING_OD, id = PEN_D, w = RING_W, cham = RING_CHAM) {
    difference() {
        union() {
            cylinder(d1 = od - 2 * cham, d2 = od, h = cham);
            translate([0, 0, cham]) cylinder(d = od, h = w - 2 * cham);
            translate([0, 0, w - cham]) cylinder(d1 = od, d2 = od - 2 * cham, h = cham);
        }
        translate([0, 0, -1]) cylinder(d = id, h = w + 2);
    }
}

/** Ring k of pen i, in the bot's frame. */
module pen_guide_ring_at(i, k, rot = 0) {
    p = station_xz(i, rot);
    translate([p[0], RING_AT[k] + (i == 0 ? 0 : PEN_LIFT), p[1]])
        rotate([-90, 0, 0]) pen_guide_ring();
}

/** Print this to find the fit: three rings at nominal and +-0,15, to try in
 *  the magazine's own bore once it is printed. The middle one is marked. */
module ring_gauge() {
    for (k = [-1 : 1])
        translate([k * (RING_OD + 4), 0, 0]) difference() {
            pen_guide_ring(od = RING_OD + k * 0.15);
            if (k == 0) translate([0, RING_OD / 2 - 1, RING_W / 2])
                rotate([0, 90, 0]) cylinder(d = 1.2, h = RING_OD, center = true);
        }
}

/** The band of the collar's REAR face the plunger may touch: outside the pen
 *  shafts' swept ring, inside the collar. Radii are from the magazine axis. */
function collar_pad_band() = [PLU_PAD_R0, min(PLU_PAD_R1, collar_sweep())];

/** One collar in the bot's frame: station i, magazine turned by `rot`, and
 *  only station 0 is pressed to the wall. No colour of its own, so a caller
 *  can say what it is - the keep-out model and the assembly disagree there. */
/** open = true draws it a quarter turn round, the way it goes in and comes
 *  out: the notches then face the drum's shoes instead of standing across
 *  them. It is how a pen is changed, and the only state in which one can be. */
module pen_collar_at(i, rot = 0, open = false) {
    p = station_xz(i, rot);
    translate([p[0], COLLAR_Y + (i == 0 ? 0 : PEN_LIFT), p[1]])
        rotate([0, station_angle(i) + rot - 90, 0]) rotate([-90, 0, 0])
            rotate([0, 0, open ? 360 / (2 * BAY_N) : 0])
                pen_collar_part();
}

// ------------------------------------------------------------ roller ------
//
// One of three. The bearing runs on the rim of the rear disc at ROLLER_AT,
// taking the Geneva's reaction so the mast only has to locate the magazine.
//
// The foot is IN FRONT of the rim, at ROLLER_Y0, and the post reaches
// backwards to the bearing. Mounted the other way round - foot behind, which
// is how this part started - the post sat at y 49,5 to 53,5 and radius 44,7,
// which is 0,8 mm inside the band the collars sweep through at y 60 to 74.
// Pulled to the front, the bracket ends at the rim's back face and the whole
// depth behind the magazine belongs to the collars and the plunger.
//
// Local frame: foot in the x/y plane at z = 0, post along +z, which maps onto
// the bot's +y. The two M3 holes lie on a line tangential to the track.

FOOT_T   = 4.0;
FOOT_W   = ROLLER_FOOT_W;   // in the config: the pads share this rim
FOOT_L   = ROLLER_FOOT_L;
FOOT_PITCH = 18.0;      // between the two M3 holes
PIN_D    = 3.0;         // the 623ZZ runs on a 3 mm shaft
BOSS_D   = 9.0;
STANDOFF = 6.0;         // foot plane to the bearing's near face

function roller_pin_z() = PLATE_REAR_Y + PLATE_T + 0.5 - ROLLER_Y0;   // 11,0

module roller_bracket() {
    difference() {
        union() {
            translate([-FOOT_W / 2, -FOOT_L / 2, 0]) cube([FOOT_W, FOOT_L, FOOT_T]);
            // the post that carries the pin, braced back to the foot. It ends
            // where the bearing begins, so the bearing lands on the rim.
            cylinder(d = BOSS_D, h = STANDOFF);
            hull() {
                translate([-BOSS_D / 2, -FOOT_L / 2, 0]) cube([BOSS_D, 2, FOOT_T + 1]);
                cylinder(d = BOSS_D, h = STANDOFF - 1);
            }
        }
        translate([0, 0, FOOT_T]) cylinder(d = PIN_D + 0.1, h = roller_pin_z());
        // Through-holes only. A captive nut here would sit in a trap open at
        // the top and fall out during assembly; the shell takes heat-set M3
        // inserts instead, which it needs anyway.
        for (sx = [-1, 1])
            translate([sx * FOOT_PITCH / 2, 0, -1]) cylinder(d = M3, h = FOOT_T + 2);
    }
}

/** One pen's return spring, drawn as the tube it sweeps: from the rear disc's
 *  spigot to the back of the collar. It is the only thing holding the three
 *  idle pens off the wall, and it is the collar that gives it its seat, which
 *  is why it is placed from here. */
module return_spring_at(i, rot = 0) {
    p  = station_xz(i, rot);
    y0 = PLATE_REAR_Y + PLATE_T;
    y1 = COLLAR_Y + (i == 0 ? 0 : PEN_LIFT);
    translate([p[0], y0, p[1]]) rotate([-90, 0, 0]) difference() {
        cylinder(d = RET_DE, h = y1 - y0);
        translate([0, 0, -1]) cylinder(d = RET_DI, h = y1 - y0 + 2);
    }
}

/** One bracket in the bot's frame. Turning it by the track angle puts its own
 *  +x along the tangent, which is the line the two M3 holes lie on, so the
 *  pair always straddles the track rather than pointing at it. */
module roller_bracket_at(i) {
    p = roller_foot_xz(i);
    translate([p[0], roller_foot_y(), p[1]])
        rotate([0, ROLLER_ANGLES[i], 0]) rotate([-90, 0, 0])
            roller_bracket();
}

// openscad -o collar.stl --export-format binstl -D PART=\"collar\" mounts.scad
PART = "collar";
if (PART == "collar") pen_collar_part();
else if (PART == "ring") pen_guide_ring();
else if (PART == "rings") ring_gauge();
else if (PART == "roller") roller_bracket();
else if (PART == "both") {
    pen_collar_part();
    translate([40, 0, 0]) roller_bracket();
}
