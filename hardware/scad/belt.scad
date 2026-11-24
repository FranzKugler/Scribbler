/**
 * belt
 * The belt bracket: one per side, and the last mechanical part of the bot.
 * It carries the idler that holds the belt in mesh on the slack side and the
 * chute that leads the slack run out past the magazine - PLAN.md 7.10 for
 * both, 7.14 for why it is not part of the shell.
 *
 * It takes NO motor load. The motor stands on the shell's own six posts;
 * this part sees the idler's 0,11 mm of preload into the belt's back and the
 * weight of however much belt is hanging, which is grams.
 *
 * Printed lying on the ramp, which is the whole reason it is its own part:
 * in the shell, front face down, the chute would be an 18 mm bridge out over
 * the pulley and its gusset would land in the pulley's hub.
 *
 * What it is not: a motor mount, and not a belt tensioner. The belt's
 * tension is the bot's weight; nothing here adjusts it.
 *
 * @author   Franz Kugler / franz _AT_ franz _MINUS_ kugler _DOT_ de
 * @version  1.0
 * @created  24.11.2026
 * @updated  24.11.2026
 */

include <scribbler_config.scad>

$fa = 2; $fs = 0.5;

M3 = 3.2;

// Local frame: the bot's own, but only the +x side is drawn and the part is
// placed mirrored for the left. z = 0 is the bot's z; y is the bot's y. No
// handedness trap here - this part is drawn in the bot's frame directly,
// because it is not a plate in the x/z plane.

/** The chute's direction and length, from the pinch to the drop. */
function bbr_dir() = let (c = bbr_chute()) c[1] - c[0];
function bbr_len() = norm(bbr_dir());
function bbr_ang() = atan2(bbr_dir()[1], bbr_dir()[0]);

// --------------------------------------------------------------- chute ----
//
// A U-channel the belt lies in: BBR_CH_T of material under the running
// surface and a flange each side, so the belt cannot wander out of the belt
// plane as it slides. Open towards the magazine, because that is the side
// the belt is pressed against it from.

module chute() {
    c = bbr_chute();
    translate([c[0][0], BELT_Y - BBR_CH_W / 2 - BBR_CH_WALL, c[0][1]])
        rotate([0, -bbr_ang(), 0])
            translate([0, 0, -BBR_CH_T])
                difference() {
                    cube([bbr_len(), BBR_CH_W + 2 * BBR_CH_WALL,
                          BBR_CH_T + BELT_T + 1.5]);
                    translate([-1, BBR_CH_WALL, BBR_CH_T])
                        cube([bbr_len() + 2, BBR_CH_W, BELT_T + 2.5]);
                }
}

// ---------------------------------------------------------- idler boss ----
//
// Stands in front of the pulley and reaches back to the bearing on a ⌀3
// steel pin. The bore is blind from the front so the pin bottoms on
// material rather than on nothing.

module idler_boss() {
    p = idler_xz(1);
    translate([p[0], bbr_y0(), p[1]]) rotate([-90, 0, 0]) difference() {
        cylinder(d = IDLER_PIN_D + 2 * BBR_T, h = bbr_pin_y0() - bbr_y0());
        translate([0, 0, 2]) cylinder(d = IDLER_PIN_D + 0.15,
                                      h = bbr_pin_y0() - bbr_y0());
    }
}

// ----------------------------------------------------------- the legs -----

module leg(b, y1) {
    translate([b[0], bbr_y0(), b[1]]) rotate([-90, 0, 0])
        cylinder(d = BBR_BOSS_D, h = y1 - bbr_y0());
}

/** A flat web joining two stations in the bot's x/z plane, BBR_T thick,
 *  over a span of depth. */
module web(a, b, y0, y1) {
    hull() for (p = [a, b]) translate([p[0], y0, p[1]])
        rotate([-90, 0, 0]) cylinder(d = BBR_T, h = y1 - y0);
}

// ------------------------------------------------------------ the part ----

module belt_bracket_part() {
    c = bbr_chute();
    p = idler_xz(1);
    difference() {
        union() {
            chute();
            idler_boss();
            // the two legs up from the plate
            leg(BBR_BOLTS[0], BBR_Y1 - BBR_CH_T);
            leg(BBR_BOLTS[1], BBR_Y1 - BBR_CH_T);
            // the feet they stand on, flat on the plate's own bosses
            for (b = BBR_BOLTS) translate([b[0], bbr_y0() - 0.01, b[1]])
                rotate([-90, 0, 0]) cylinder(d = BBR_BOSS_D + 3, h = 3);
            // Webs. NOT to the chute's inner end: that line would run
            // straight through the pulley's hub, and the inner 30 mm of the
            // chute is a cantilever for exactly that reason - which costs
            // nothing, because what hangs on it is a slack belt.
            // Everything outboard runs in the band y 35..45, which is the
            // only depth where the pulley is just its ⌀9,68 of teeth: in
            // front of it (y 27..34) and behind it (47..49) the ⌀20 hub and
            // its flange block the whole corridor. And it passes ABOVE the
            // outer motor post, which occupies z -20..-11 over every depth
            // there is - under it would have left a 4 mm slot between the
            // post and the shell's wall, which is not a place to put a web.
            web(BBR_BOLTS[0], BBR_BOLTS[1], BBR_Y1 - 10, BBR_Y1);
            web(BBR_BOLTS[1], [67, -8], BBR_Y1 - 10, BBR_Y1);
            web([67, -8], [BELT_DROP_X - 5, BELT_CHUTE_Z + 5],
                BBR_Y1 - 10, BBR_Y1);
            // and the cross-member inboard to the idler boss, which passes
            // in FRONT of the pulley and so may cross its station
            web(BBR_BOLTS[0], p, bbr_y0(), bbr_pin_y0());
        }
        // the two bolts, from the front through the plate's bosses
        for (b = BBR_BOLTS) translate([b[0], bbr_y0() - 1, b[1]])
            rotate([-90, 0, 0]) cylinder(d = M3, h = 40);
        // The pulley's own envelope, taken out of whatever reaches into it.
        // The chute's line is tangent to the teeth at the pulley's bottom -
        // that is where the belt leaves - so the channel's inboard lip would
        // otherwise sit inside them. Cutting it here is not a repair: it is
        // what shapes the chute's mouth, and the belt runs from the teeth
        // onto the ramp across the 2 mm it leaves.
        translate([AXIS_DX / 2, 0, 0]) rotate([-90, 0, 0]) {
            translate([0, 0, BELT_Y - PULLEY_FRONT - 1])
                cylinder(d = PULLEY_HUB_D + 2, h = 9);
            translate([0, 0, BELT_Y - 6])
                cylinder(d = PULLEY_TOOTH_D + 3, h = 12);
            translate([0, 0, BELT_Y + 6])
                cylinder(d = PULLEY_HUB_D + 2, h = PULLEY_BACK - 4);
        }
        // and the chute's channel again, in case a web crossed it
        c0 = bbr_chute();
        translate([c0[0][0], BELT_Y - BBR_CH_W / 2, c0[0][1]])
            rotate([0, -bbr_ang(), 0]) translate([-2, 0, 0])
                cube([bbr_len() + 4, BBR_CH_W, BELT_T + 4]);
    }
}

/** Both of them, in the bot's frame. */
module belt_brackets() {
    for (sx = [-1, 1]) mirror([sx < 0 ? 1 : 0, 0, 0]) belt_bracket_part();
}

// openscad -o belt.stl --export-format binstl -D PART=\"bracket\" belt.scad
PART = "bracket";
if (PART == "bracket") belt_bracket_part();
else if (PART == "both") belt_brackets();
