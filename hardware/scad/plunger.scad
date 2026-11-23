/**
 * plunger
 * What presses the working pen on the wall, and lets go of it so the magazine
 * can index. Two printed parts - a rail bolted to the chassis and a carrier
 * sliding on it - plus a 6 mm rod, one tension spring and an MG90S.
 *
 * It moves along y and nothing else, and that is the whole point. The ring the
 * pen shafts sweep, r = 31 to 42 about the magazine axis, is forbidden to
 * anything fixed at every angle AND every depth, because a 130 mm tail is in
 * it all the way back. A lever reaching in to the pen has to swing out of that
 * ring before the magazine may turn, which forces its axis along z and puts
 * its servo either into the right motor or into the core. This never enters
 * the ring: it touches the collar's rear face in the band r 43 to 48,5, which
 * is outside the shafts and still on the collar, and it clears the way by
 * pulling straight back behind the collars.
 *
 * The force is the spring's, never the servo's. Drawing, the servo's pin idles
 * in the slot's lost motion and the pen stops on the wall wherever the wall
 * is, so the force does not depend on the standoff and the servo holds nothing
 * for the length of a job. Free, the servo pulls the carrier back against the
 * spring; peak load is 7,9 N on a 6,5 mm crank, 51 N*mm, 29 % of an MG90S.
 * With the carrier back, nothing fixed touches any collar, so the index
 * drive sees no friction from it at all - the number that killed the cam ring.
 *
 * What it is not: adjustable. The pen force is whatever the spring gives at
 * the drawing position; it is set by choosing the spring, not by a screw.
 * Measure it against the pen with a scale before trusting PLAN.md 7.4.
 *
 * Local frame of both parts, which is also the print orientation:
 *   +x  along the rail = the bot's +y, x = 0 at PLU_RAIL_Y0
 *   +y  tangential     = the bot's -x
 *   +z  radial outward = the bot's +z, z = 0 on the guide rod's axis
 *
 * @author   Franz Kugler / franz _AT_ franz _MINUS_ kugler _DOT_ de
 * @version  1.1
 * @created  22.11.2026
 * @updated  23.11.2026
 */

include <scribbler_config.scad>
use <vitamins.scad>

$fa = 2; $fs = 0.4;

M3     = 3.2;
WALL   = PLU_WALL;
RAIL_L = PLU_RAIL_Y1 - PLU_RAIL_Y0;
Z0     = PLU_RINNER - PLU_R;          // -4, the rail's inner face
Z1     = Z0 + PLU_RAIL_H;             // 12, its outer face
HALF   = PLU_RAIL_W / 2;              // 12
CHAN   = PLU_CAR_HALF + 0.4;          // 9,0: inner half-width of the channel
FOOT_T = PLU_FOOT_T;
ROD_X0 = 55.0;                        // where the rod begins, in the bot's y

function local_x(y) = y - PLU_RAIL_Y0;

// --------------------------------------------------------------- rail -----
//
// An inverted U - two side walls and an outer web - open on the inner side so
// the carrier's pad can hang through it to the collar. The rod runs on the
// centre plane and the spring directly above it; the walls are what stop the
// carrier turning, which is why nothing else may live between them.

module rail_part() {
    difference() {
        union() {
            for (sy = [-1, 1])
                translate([0, sy * CHAN, Z0]) cube([RAIL_L, HALF - CHAN, PLU_RAIL_H]);
            translate([0, -HALF, Z1 - WALL]) cube([RAIL_L, PLU_RAIL_W, WALL]);
            // the foot, and the two walls that carry the rod
            translate([0, -HALF, Z0]) cube([FOOT_T, PLU_RAIL_W, PLU_RAIL_H]);
            for (x = [local_x(ROD_X0) - WALL, RAIL_L - WALL])
                translate([x, -HALF, Z0]) cube([WALL, PLU_RAIL_W, PLU_RAIL_H]);
            // the spring's anchor bar
            translate([local_x(ZUG_ANCHOR_Y) - WALL, -HALF, Z0])
                cube([WALL, PLU_RAIL_W, PLU_RAIL_H]);
            // a local thickening of the side wall for the servo's tab screws
            translate([local_x(PLU_SERVO_Y) - MG90S_TABS / 2 - 2, CHAN, Z0])
                cube([MG90S_TABS + 4, HALF - CHAN, PLU_RAIL_H]);
        }
        // the rod, and the lane the spring passes through
        translate([local_x(ROD_X0), 0, 0]) rotate([0, 90, 0])
            cylinder(d = PLU_ROD_D + 0.15, h = RAIL_L);
        translate([local_x(ZUG_ANCHOR_Y), 0, zug_z()]) rotate([0, 90, 0])
            cylinder(d = ZUG_DE + 1.5, h = RAIL_L);
        // the cross pin the spring's front hook catches
        translate([local_x(ZUG_ANCHOR_Y) - WALL / 2, -HALF - 1, zug_z()])
            rotate([-90, 0, 0]) cylinder(d = M3, h = PLU_RAIL_W + 2);
        // The servo: shaft through the side wall on the rod's own level, so
        // its crank sweeps in the plane the carrier moves in. The crank runs
        // just inside that wall, clear of the rod on the centre plane.
        translate([local_x(PLU_SERVO_Y), HALF + 1, 0]) rotate([90, 0, 0])
            cylinder(d = 2 * PLU_CRANK + 8, h = HALF - CHAN + 2);
        for (sx = [-1, 1])
            translate([local_x(PLU_SERVO_Y) + sx * (MG90S_TABS / 2 - 2), HALF + 1, 0])
                rotate([90, 0, 0]) cylinder(d = M3, h = HALF - CHAN + 2);
        // the foot's two bolts into the chassis
        for (sy = [-1, 1])
            translate([-1, sy * PLU_FOOT_PITCH / 2, 0]) rotate([0, 90, 0])
                cylinder(d = M3, h = FOOT_T + 2);
    }
}

// ------------------------------------------------------------ carrier -----
//
// Fills the channel, slides on the rod. The pad hangs through the open inner
// side; the spring's lug stands above the rod by exactly as far as the pad
// hangs below it, so the two pulls cancel about the rod and the guide carries
// no side load it does not have to. The slot in the outer face takes the
// servo's crank pin with PLU_SLOT_LOST of lost motion, which is what leaves
// the force to the spring.

module carrier_part() {
    difference() {
        union() {
            translate([0, -PLU_CAR_HALF, Z0])
                cube([PLU_CARRIER_L, 2 * PLU_CAR_HALF, Z1 - WALL - Z0 - 0.4]);
            // the pad, hanging to the collar's band
            translate([0, -PLU_CAR_HALF, PLU_PAD_R0 - PLU_R])
                cube([PLU_PAD_T, 2 * PLU_CAR_HALF, Z0 - (PLU_PAD_R0 - PLU_R) + 0.1]);
        }
        translate([-1, 0, 0]) rotate([0, 90, 0])
            cylinder(d = PLU_ROD_D + 0.35, h = PLU_CARRIER_L + 2);
        // the cross pin the spring's rear hook catches, at the FRONT face so
        // the spring never has to pass through the carrier
        translate([WALL / 2, -PLU_CAR_HALF - 1, zug_z()])
            rotate([-90, 0, 0]) cylinder(d = M3, h = 2 * PLU_CAR_HALF + 2);
        // the crank pin's slot, open on the servo's side
        translate([plu_slot_x0(), PLU_CAR_HALF - 4, -PLU_CRANK - PLU_PIN_D / 2])
            cube([PLU_SLOT_LOST + PLU_PIN_D, 5, 2 * PLU_CRANK + PLU_PIN_D]);
    }
}

// --------------------------------------------------------- in the bot -----

// Again one module per part, so an assembly can colour them apart: a colour
// put on the outside of a group cannot be undone from inside it.

/** The transform from the parts' own frame into the bot's. Everything below
 *  goes through this, so the rail's position is written down once. */
module plunger_frame() {
    translate([0, PLU_RAIL_Y0, CAR_Z + PLU_R]) rotate([0, 0, 90]) children();
}

module plunger_rail_at() {
    plunger_frame() rail_part();
}

/** `free` draws the retracted state, with the pen off the wall. */
module plunger_carrier_at(free = false) {
    plunger_frame()
        translate([local_x(plu_y_draw()) + (free ? plu_stroke() : 0), 0, 0])
            carrier_part();
}

module plunger_rod_at() {
    plunger_frame() translate([local_x(ROD_X0), 0, 0]) rotate([0, 90, 0])
        cylinder(d = PLU_ROD_D, h = RAIL_L - local_x(ROD_X0) - 1);
}

/** The tension spring, drawn as the tube it sweeps. */
module plunger_spring_at(free = false) {
    plunger_frame() translate([local_x(ZUG_ANCHOR_Y), 0, zug_z()])
        rotate([0, 90, 0])
            cylinder(d = ZUG_DE, h = plu_lug_y(free) - ZUG_ANCHOR_Y);
}

/** The servo on the rail's side, shaft pointing at -x into the rail. */
module plunger_servo_at() {
    translate([PLU_RAIL_W / 2, PLU_SERVO_Y, CAR_Z + PLU_R])
        rotate([0, 0, -90]) servo_mg90s();
}

/** Both parts in the bot's frame. `free` draws the retracted state. */
module plunger(free = false) {
    plunger_rail_at();
    plunger_carrier_at(free);
    color([0.6, 0.6, 0.65]) plunger_rod_at();
    color([0.7, 0.7, 0.75]) plunger_spring_at(free);
    plunger_servo_at();
}

// openscad -o plunger_rail.stl --export-format binstl -D PART=\"rail\" plunger.scad
PART = "rail";
if (PART == "rail") rail_part();
else if (PART == "carrier") carrier_part();
else if (PART == "both") {
    rail_part();
    translate([0, PLU_RAIL_W + 5, 0]) carrier_part();
}
