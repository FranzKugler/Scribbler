/**
 * assembly
 * The bot as it would stand on the bench: every part in its own colour, in
 * its place, nothing abstracted away. This is the file to look at; its sister
 * scribbler_geometry.scad is the file to believe.
 *
 *   openscad assembly.scad                      # look at it
 *   openscad -o asm.png --imgsize=1400,1400 assembly.scad
 *   openscad -o asm.png -D EXPLODE=30 assembly.scad       # pulled apart
 *   openscad -o asm.png -D STATE=\"free\" assembly.scad     # plunger retracted
 *
 * Every placement here comes from the module that owns the part - magazine()
 * from magazine.scad, core_*_at() from core.scad, plunger_*_at() from
 * plunger.scad, pen_collar_at() and roller_bracket_at() from mounts.scad,
 * pen_at(), mast() and board() from vitamins.scad. Nothing is positioned in
 * this file, because then the position would live in two places and one of
 * them would go stale. What this file owns is the colours and the explode.
 *
 * What it is not: the collision model. It draws the printed parts, not the
 * keep-out bodies the 43 clearances are written against, so a part that has
 * outgrown its keep-out looks perfectly fine here. Run scribbler_geometry.scad
 * for that - it is the one that prints the report and asserts on it. This file
 * prints the report too, but only so a picture cannot quietly be of a layout
 * that no longer passes.
 *
 * It is also not an exploded assembly drawing: EXPLODE moves whole groups
 * along their own assembly direction, far enough to see between them, and no
 * further thought than that has gone into it.
 *
 * @author   Franz Kugler / franz _AT_ franz _MINUS_ kugler _DOT_ de
 * @version  1.0
 * @created  23.11.2026
 * @updated  23.11.2026
 */

include <scribbler_config.scad>
use <vitamins.scad>
use <geneva.scad>
use <magazine.scad>
use <core.scad>
use <shell.scad>
use <mounts.scad>
use <plunger.scad>
use <belt.scad>

// --------------------------------------------------------------- knobs -----

STATE       = "draw";     // "draw" - pen on the wall; "free" - plunger back
CRANK_TURNS = 2;          // turns of the crank over one animation cycle
EXPLODE     = 0;          // mm between the groups; 30 reads well
SHOW_WALL   = true;       // the plane y = 0 the whole frame is measured from
SHOW_BELT   = true;       // where the two belts leave, indicative only
SHOW_BOARD  = true;
SHOW_CABLE  = true;       // and the cable the bot is powered through
SHOW_LONG   = true;       // two of the four pens are the 130 mm ones
SHOW_LID    = true;       // the shell's rear lid; false to look inside
REPORT      = true;

$fa = 2; $fs = 0.5;

// The bot is looked at from the room, so the camera has to be on the +y side
// or the wall is all there is to see. --camera overrides this, and so does
// dragging in the GUI; it is only where the view starts.
$vpr = [72, 0, 205];
$vpt = [0, 45, -25];
$vpd = 950;

free      = (STATE == "free");
crank_deg = 360 * CRANK_TURNS * $t;
car_rot   = gen_total_angle(crank_deg);

function pen_len(i) = (SHOW_LONG && i % 2 == 0) ? PEN_LEN_LONG : PEN_LEN_SHORT;

// -------------------------------------------------------------- colours ----
//
// One colour per printed part, so a picture can be talked about. Bought parts
// share a grey on purpose: they are not the subject. The four pens get the
// four colours the whole changer exists for.

C_CHASSIS  = [0.20, 0.42, 0.66];        // the shell: plate, wall and posts
C_LID      = [0.30, 0.52, 0.74];        // its rear lid, a shade lighter
C_MAGAZINE = [0.93, 0.62, 0.16];        // the drum, one printed part
C_BRACKET  = [0.25, 0.62, 0.35];        // core bracket on the mast
C_RING     = [0.95, 0.85, 0.30];        // the two guide rings per pen
C_IDLER    = [0.90, 0.55, 0.10];        // the belt idler, one per pulley
C_BELTBR   = [0.55, 0.30, 0.12];        // the bracket that carries it
C_CRANK    = [0.56, 0.35, 0.70];        // Geneva crank on the servo
C_COLLAR   = [0.80, 0.25, 0.25];        // one per pen, clamped
C_ROLLER   = [0.58, 0.53, 0.18];        // roller brackets, three of them
C_RAIL     = [0.14, 0.24, 0.50];        // plunger rail, bolted to the chassis
C_CARRIER  = [0.82, 0.32, 0.62];        // plunger carrier, sliding on the rod
C_STEEL    = [0.62, 0.64, 0.67];        // mast, guide rod, pins
C_SPRING   = [0.78, 0.79, 0.81];
C_LEAD     = [0.85, 0.72, 0.25];        // the index servo's lead, in the mast
C_BOUGHT   = [0.38, 0.42, 0.46];        // motors, pulleys, servos, bearings
C_WALL     = [0.90, 0.88, 0.84, 0.30];
C_BELT     = [0.15, 0.15, 0.17, 0.80];
C_PEN      = [[0.12, 0.12, 0.12],       // station 0, the working one
              [0.82, 0.16, 0.16],
              [0.16, 0.34, 0.80],
              [0.16, 0.60, 0.26]];

module legend() {
    echo("--- assembly: who is what colour ---");
    echo("  blau       Chassis          orange   Magazin");
    echo("  gruen      Mastbock         gelb     Fuehrungsringe");
    echo("  violett    Kurbel           rot      Buende (4)");
    echo("  oliv       Rollenboecke (3) navy     Stoesselschiene");
    echo("  magenta    Stoesselschlitten grau    Kaufteile, Mast, Stange");
    echo("  orange     Andrucklager (2)   hellblau Deckel");
    echo("  ocker      Servoleitung im Mast");
    echo(str("  Stifte in den vier Farben; Zustand: ", STATE,
             ", EXPLODE = ", EXPLODE));
}

// ---------------------------------------------------------- the explode ----
//
// Each group moves along the direction it would really come off in: the
// magazine and the index drive slide backwards off the mast, the board lifts
// off its standoffs backwards, and the plunger lifts radially outwards off the
// chassis. The chassis itself never moves - it is the datum.

module back(n) { translate([0, n * EXPLODE, 0]) children(); }
module out(n)  { translate([0, 0, n * EXPLODE]) children(); }

// ------------------------------------------------------------ the parts ----

module printed_chassis() {
    color(C_CHASSIS) chassis();
}

// Comes off backwards, which is also the only way a pen goes in or out.
module printed_lid() {
    back(3) color(C_LID) lid();
}

// The drum, its four pens, their collars and their return springs: one group,
// because they come off the mast together.
module printed_magazine() {
    back(1) {
        color(C_MAGAZINE) magazine(car_rot);
        for (i = [0 : PEN_COUNT - 1]) {
            color(C_PEN[i]) pen_at(i, car_rot, pen_len(i));
            color(C_COLLAR) pen_collar_at(i, car_rot);
            color(C_SPRING) return_spring_at(i, car_rot);
            // the two guide rings: what actually slides in the sleeve
            for (k = [0, 1]) color(C_RING) pen_guide_ring_at(i, k, car_rot);
        }
        // the two bushings the hub turns on, collars recessed in each end
        color(C_BOUGHT) mast_bushings();
    }
}

// The index drive, behind the magazine and inside the ring its shafts sweep.
module printed_core() {
    back(2) {
        color(C_BRACKET) core_bracket_at();
        color(C_CRANK)   core_crank_at(crank_deg);
        color(C_BOUGHT)  core_servo_at();
        color(C_BOUGHT)  core_hall_at();
    }
    color(C_STEEL) mast();
    if (SHOW_CABLE) color(C_LEAD) mast_lead();
}

// Three bearings on the rear disc's rim, each on its own bracket. They take
// the Geneva's reaction so the mast only has to locate the magazine.
module printed_rollers() {
    back(1) for (i = [0 : len(ROLLER_ANGLES) - 1]) {
        a = ROLLER_ANGLES[i];
        color(C_ROLLER) roller_bracket_at(i);
        color(C_BOUGHT) translate([ROLLER_AT * sin(a), roller_bearing_y(),
                                   CAR_Z + ROLLER_AT * cos(a)]) bearing_623zz();
    }
}

// What holds the working pen on the wall. Lifts outwards, away from the
// collars it reaches over.
module printed_plunger() {
    out(1) {
        color(C_RAIL)    plunger_rail_at();
        color(C_CARRIER) plunger_carrier_at(free);
        color(C_STEEL)   plunger_rod_at();
        color(C_SPRING)  plunger_spring_at(free);
        color(C_BOUGHT)  plunger_servo_at();
    }
}

module bought_drive() {
    for (sx = [-1, 1]) {
        translate([sx * AXIS_DX / 2, MOTOR_FACE_Y, 0]) color(C_BOUGHT) nema17();
        translate([sx * AXIS_DX / 2, BELT_Y, 0]) color(C_BOUGHT) gt2_pulley_16t();
        color(C_IDLER) belt_idler(sx);
    }
    // the bracket that holds the idler in and leads the slack run out
    color(C_BELTBR) belt_brackets();
}

// ------------------------------------------------------- what is around ----

// The wall the bot slides on. The frame's y = 0, and the three pads are the
// only things that touch it.
module wall() {
    color(C_WALL) translate([-110, -2.0, -200]) cube([220, 2.0, 340]);
}

// One belt, drawn as the three runs it really has: up and out to each anchor,
// and the two that go straight down from the idlers into the slack U that
// hangs under the bot. The U itself is not drawn - how deep it hangs is the
// builder's business - but the down-runs are, because they are the reason
// the wrap is so small without an idler.
//
// The anchor angle is indicative: it depends on where the bot hangs. What is
// NOT indicative is that the belt runs on edge - the 6 mm width lies along
// the pulley axis and only the 1,38 mm back is in the x/z plane. Drawn flat
// it looks like a ribbon facing the room and makes the belt corridor look
// far wider than it is.
module belts(angle = 40, len = 150, drop = 120) {
    for (sx = [-1, 1]) {
        // up to the anchor, leaving at the pitch circle
        color(C_BELT) translate([sx * AXIS_DX / 2, BELT_Y - BELT_W / 2, 0])
            rotate([0, sx * angle, 0])
                translate([-BELT_T / 2, 0, PULLEY_D / 2])
                    cube([BELT_T, BELT_W, len]);
        // and down from the pinch into the U
        color(C_BELT)
            translate([sx * (AXIS_DX / 2 - PULLEY_D / 2) - BELT_T / 2,
                       BELT_Y - BELT_W / 2, -drop])
                cube([BELT_T, BELT_W, drop]);
    }
}

// ---------------------------------------------------------------- scene -----

module assembly() {
    if (SHOW_WALL) wall();
    if (SHOW_BELT) belts();
    bought_drive();
    printed_chassis();
    printed_magazine();
    printed_core();
    printed_rollers();
    printed_plunger();
    if (SHOW_LID) printed_lid();
    if (SHOW_BOARD) back(1) board();
    if (SHOW_CABLE) back(1) usb_cable();
    // the two points the whole frame is measured from
    color([1, 0, 0]) translate([0, 0, -PEN_DROP]) sphere(r = 2.0, $fn = 20);
    color([0.2, 0.2, 0.2]) sphere(r = 1.2, $fn = 16);
}

legend();
if (REPORT) report();
assembly();
