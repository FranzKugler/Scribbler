/**
 * magazine
 * The pen drum: one printed part carrying four pens, running on the fixed
 * mast, driven by the Geneva wheel on its rear stub.
 *
 * Printed standing on its axis, 48,5 mm tall. Every bore is then vertical and
 * comes out round, the discs print as solid layers, and nothing overhangs:
 * the webs and sleeves are all parallel to the axis.
 *
 * The discs are grown from features - hub, arms, sleeve bosses, and on the
 * rear disc a rim - instead of being cut out of a full circle. A full disc
 * would weigh 45 g each, and this part hangs 76 mm below the pulley axes,
 * which is where Kinematics::Geometry::axesToCenterOfMass is paid for.
 *
 * Station 0 is the working station, at the top of the pitch circle; station 2
 * is at the bottom, which is where pens are changed. Nothing marks them apart
 * in the geometry - the magnets do that, one of them reversed.
 *
 * What it is not: the pen guides' final fit. PEN_FIT is a nominal sliding fit
 * on a 10 mm shaft and no printer hits that off the drawing; print the test
 * ring at the bottom of this file first and scale from what it gives.
 *
 * @author   Franz Kugler / franz _AT_ franz _MINUS_ kugler _DOT_ de
 * @version  1.0
 * @created  22.11.2026
 * @updated  22.11.2026
 */

include <scribbler_config.scad>

$fa = 2; $fs = 0.4;

FRONT_Y0 = PLATE_FRONT_Y;
FRONT_Y1 = PLATE_FRONT_Y + PLATE_T;
REAR_Y0  = PLATE_REAR_Y;
REAR_Y1  = PLATE_REAR_Y + PLATE_T;
CAGE_H   = REAR_Y1 - FRONT_Y0;          // 44,5
STUB_Y1  = GEN_Y + GEN_W;               // the hub ends past the Geneva wheel

// Local frame of the printed part: axis on +z, z = 0 at the front disc's
// front face, and x/y as the bot's x/z. Left handed like the chassis, so the
// part carries one mirror - see the handedness note in scribbler_config.scad.
// Here it changes no geometry at all, because everything on this part sits at
// four-fold symmetric angles; what it changes is WHICH bore is station 0, and
// that is the one the hall has to recognise.
function local_z(y) = y - FRONT_Y0;

// ---------------------------------------------------------------- discs ----

// Hub, four arms and four sleeve bosses - the pattern both discs share. The
// boss is SLEEVE_OD on both, which is exactly flush with PLATE_R: the rear
// disc's rim is the rollers' track, and nothing the disc carries may stand
// through it. The spring's bigger seat is a separate flange, behind them.
module disc_spine(t, boss = SLEEVE_OD) {
    cylinder(d = HUB_OD, h = t);
    for (i = [0 : PEN_COUNT - 1]) rotate([0, 0, station_part_angle(i)]) {
        translate([-ARM_W / 2, 0, 0]) cube([ARM_W, CAR_R, t]);
        translate([0, CAR_R, 0]) cylinder(d = boss, h = t);
    }
}

module front_disc() {
    translate([0, 0, local_z(FRONT_Y0)]) disc_spine(PLATE_T);
}

// The rear disc adds the rim the three rollers run on. It has to be a closed
// ring: the rollers stand still while the magazine turns.
//
// And it carries the return springs' seats - a flange of RET_SEAT_D round
// each sleeve, reaching r 47,5, which is 3,3 mm PAST the track. So the flange
// gets only the rear RET_SEAT_T of the disc, behind the bearings, and the
// front of the disc stays a clean circle of PLATE_R. Drawn through the whole
// plate, as it was, the four flanges swept the three bearings off their pins
// once per station.
module rear_disc() {
    translate([0, 0, local_z(REAR_Y0)]) {
        disc_spine(PLATE_T);
        translate([0, 0, PLATE_T - RET_SEAT_T])
            for (i = [0 : PEN_COUNT - 1]) rotate([0, 0, station_part_angle(i)])
                translate([0, CAR_R, 0])
                    cylinder(d = RET_SEAT_D, h = RET_SEAT_T);
        difference() {
            cylinder(r = PLATE_R, h = PLATE_T);
            translate([0, 0, -1]) cylinder(r = PLATE_R - RIM_W, h = PLATE_T + 2);
        }
    }
}

// ----------------------------------------------------------- the cage ------

module sleeves() {
    for (i = [0 : PEN_COUNT - 1]) rotate([0, 0, station_part_angle(i)])
        translate([0, CAR_R, 0]) cylinder(d = SLEEVE_OD, h = CAGE_H);
}

module webs() {
    for (i = [0 : PEN_COUNT - 1]) rotate([0, 0, station_part_angle(i)])
        translate([-WEB_T / 2, 0, 0]) cube([WEB_T, CAR_R, CAGE_H]);
}

// Behind the rear disc each sleeve carries on as a spigot. The return spring
// runs over it, seated on the disc's back face; it is also 6 mm more of rear
// guide for the pen, which costs nothing because the depth is already paid.
module rear_spigots() {
    for (i = [0 : PEN_COUNT - 1]) rotate([0, 0, station_part_angle(i)])
        translate([0, CAR_R, local_z(REAR_Y1) - 0.01])
            cylinder(d = SLEEVE_OD, h = RET_GUIDE + 0.01);
}

module hub() {
    cylinder(d = HUB_OD, h = CAGE_H);
    // the stub that carries the Geneva wheel, behind the rear disc
    translate([0, 0, CAGE_H - 0.01])
        cylinder(d = HUB_STUB_OD, h = local_z(STUB_Y1) - CAGE_H + 0.01);
}

// --------------------------------------------------------- what is cut -----

module pen_bores() {
    for (i = [0 : PEN_COUNT - 1]) rotate([0, 0, station_part_angle(i)])
        translate([0, CAR_R, -1]) {
            cylinder(d = PEN_FIT, h = local_z(REAR_Y1) + RET_GUIDE + 2);
            // lead-in at the spigot's end, so a pen finds its hole blind
            translate([0, 0, local_z(REAR_Y1) + RET_GUIDE + 1 - 1.5])
                cylinder(d1 = PEN_FIT, d2 = PEN_FIT + 3, h = 1.5 + 1);
        }
}

module magnet_pockets() {
    for (i = [0 : PEN_COUNT - 1]) rotate([0, 0, station_part_angle(i)])
        translate([0, MAGNET_R, local_z(REAR_Y1) - MAGNET_H])
            cylinder(d = MAGNET_D, h = MAGNET_H + 1);
}

// The spring pocket eats most of the rear sleeve's wall, so the pocket must
// not also break into the magnet. Both sit on the same radius line; this is
// the clearance between them.
function magnet_to_sleeve() = (CAR_R - SLEEVE_OD / 2) - (MAGNET_R + MAGNET_D / 2);

module mast_bore() {
    translate([0, 0, -1]) cylinder(d = HUB_BORE, h = local_z(STUB_Y1) + 2);
}

// ------------------------------------------------------------- the part ----

module magazine_part() {
    mirror([0, 1, 0]) difference() {
        union() {
            hub();
            sleeves();
            rear_spigots();
            webs();
            front_disc();
            rear_disc();
        }
        pen_bores();
        magnet_pockets();
        mast_bore();
    }
}

/** In the bot's frame: axis along +y at (0, *, CAR_Z), rotated by `rot`. */
module magazine(rot = 0) {
    translate([0, FRONT_Y0, CAR_Z]) rotate([-90, 0, 0]) rotate([0, 0, rot])
        magazine_part();
}

// ---------------------------------------------------------- fit gauge ------
//
// Print this first. It is one sleeve, 12 mm of it, at three bores: nominal,
// and +-0,15. Whichever slides without rattling is the PEN_FIT to use.
module fit_gauge() {
    for (i = [-1 : 1])
        translate([i * (SLEEVE_OD + 2), 0, 0]) difference() {
            cylinder(d = SLEEVE_OD, h = 12);
            translate([0, 0, -1]) cylinder(d = PEN_FIT + i * 0.15, h = 14);
            translate([-1, SLEEVE_OD / 2 - 1.2, 1]) cube([2, 2, 2]);  // marks the middle one
        }
}

// openscad -o magazine.stl --export-format binstl -D PART=\"magazine\" magazine.scad
PART = "magazine";
if (PART == "magazine") magazine_part();
else if (PART == "gauge") fit_gauge();
