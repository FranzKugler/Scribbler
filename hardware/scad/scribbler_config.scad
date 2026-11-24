/**
 * scribbler_config
 * Every number the pen changer is built from, in one place, with the source of
 * each one beside it. Nothing here produces geometry.
 *
 * Frame: origin is the midpoint of the two pulley axes, projected onto the wall.
 *   +x  to the right, along the line between the pulley axes
 *   +y  away from the wall, into the room (the wall is the plane y = 0)
 *   +z  up
 * The pulley axes are therefore at (+-AXIS_DX/2, BELT_Y, 0) and the working pen
 * at (0, *, -PEN_DROP). With PEN_DROP = 0 the pen is the origin, which is the
 * one case Kinematics describes today.
 *
 * Sources
 *   [K]  src/Kinematics.h, struct Geometry - the firmware's own numbers
 *   [S]  hardware/mural/Mural v2.step, measured 22.11.2026
 *   [D]  design choice of this project, with the reason given
 *
 * What it is not: a parts library. Shapes live in vitamins.scad, geneva.scad
 * and scribbler_geometry.scad.
 *
 * @author   Franz Kugler / franz _AT_ franz _MINUS_ kugler _DOT_ de
 * @version  1.1
 * @created  22.11.2026
 * @updated  23.11.2026
 */

// ---------------------------------------------------------------- the bot ---

AXIS_DX        = 89.50;   // [K] pulleyAxisDistance, centre to centre
BELT_Y         = 41.00;   // [K] midPulleyToWall: belt plane to the wall
PULLEY_D       = 10.14926;// [K] pulleyDiameter, effective, belt included
PULLEY_TEETH   = 16;      // [K] GT2, 16 teeth - and nothing to do with GEN_N,
                          //   which is what the wrap echo used to multiply
MASS_BASE      = 0.55;    // [K] massKg, Mural's bot as it stands
COM_BELOW_AXES = 10.0;    // [K] axesToCenterOfMass

// 17HS08-1004S, bought. Mural fits a 17HS4023, 0,85 mm longer; nothing in the
// layout depends on that, because the body hangs outside the shell. What does
// matter is MOTOR_FACE_Y below: the front face caps where the rear plate and
// the index drive may sit, and there the margin is 1,5 mm.
MOTOR_BODY     = 42.29;   // [S] square across the flats, both motors
MOTOR_LEN      = 22.15;   // [S] 17HS08-1004S, measured from its STEP
MOTOR_SHAFT_D  = 5.0;     // [S]
MOTOR_SHAFT_L  = 19.6;    // [S] out of the mounting face

// The pulley, measured from hardware/stl/gt2_pulley_16t_b5.stl: hub and lower
// flange in one piece at 20,0, teeth 9,68 over 12,0, upper flange 13,7, 22,0
// over all. Mural's is a different part - 13,0 over the flanges and 14,0 long
// - so the carrier cannot simply be copied. The pitch circle is the same,
// which is all Kinematics::Geometry::pulleyDiameter cares about.
PULLEY_HUB_D    = 20.0;
PULLEY_TOOTH_D  =  9.68;
PULLEY_TOOTH_W  = 12.0;
PULLEY_HUB_L    =  7.0;   // from the hub end to where the teeth begin
PULLEY_BACK     =  8.0;   // belt plane to the upper flange's end
PULLEY_FRONT    = 14.0;   // belt plane to the hub's end
PULLEY_SEAT_GAP =  1.0;   // between that flange and the motor's face

// [D] The motor follows the pulley, not the other way round: the belt plane is
// a calibrated firmware constant, the carrier is a part still to be printed.
// Mural has the face at 51,0 because its pulley is 8 mm shorter behind the
// belt. Seating this one gives 50,0.
MOTOR_FACE_Y   = BELT_Y + PULLEY_BACK + PULLEY_SEAT_GAP;
SHAFT_TIP_Y    = MOTOR_FACE_Y - MOTOR_SHAFT_L;

MOTOR_BOLT_PITCH = 31.0;  // [S] NEMA 17

// [D] Three bolts per motor, not four. The one left out is the OUTER UPPER
// one, at |x| = 60,25 and z = +15,5. It is outside the belt corridor and
// above the pulley axes, which is exactly the quadrant the belt sweeps - and
// a motor bolt is not a hole in a plate, it is the far end of a post that has
// to reach from the plate at y = 5 back to the motor's face at y = 50 and
// therefore straight through the belt plane at y = 41. The hole on its own is
// harmless, being 36 mm in front of the belt; what is not harmless is leaving
// an invitation to build the post. Three bolts hold a NEMA 17.
function motor_bolts() =
    [for (sx = [-1, 1], hx = [-1, 1], hz = [-1, 1])
        if (!(sx * hx > 0 && hz > 0))
            [sx * AXIS_DX / 2 + hx * MOTOR_BOLT_PITCH / 2,
             hz * MOTOR_BOLT_PITCH / 2]];

// Of the bolts that are above the axes, how far the worst one stays inside
// the corridor. Below the axes there is no belt at all, so they do not count.
function motor_bolt_corridor() =
    min([for (b = motor_bolts()) if (b[1] > 0) CORRIDOR_X - abs(b[0])]);

SHELL_W        = 170.0;   // [S] overall width at the motor band
SHELL_TOP_Z    =  116.5;  // [S] top edge of Mural's shell
SHELL_BOT_Z    = -29.2;   // [S] bottom edge of Mural's shell

// The belts leave the pulleys upwards and outwards, in the plane y = BELT_Y.
// Above the pulley axes nothing may stick out past them, or the belt rubs.
CORRIDOR_X     = AXIS_DX / 2;             // [S] 44.75
// The belt runs on edge: its 6 mm width lies along the pulley axis, which is
// the bot's y, and only its thickness is in the x/z plane.
BELT_W         = 6.0;     // [S] GT2, 6 mm wide
BELT_T         = 1.38;    // [S] overall, teeth included
BELT_TOOTH_H   = 0.75;    // [S] GT2 tooth height
BELT_PLD       = 0.254;   // [S] pitch line distance, back of the belt to pitch

// ------------------------------------------------------- the belt idlers ---
//
// [S] It is ONE belt, not two. Both its ends are anchored at the wall, it
// comes down to the bot, round one pulley, hangs in a slack U underneath and
// goes back up round the other to its own anchor.
//
// [D] That is what makes an idler structural rather than a nicety. The run
// after the pulley is the SLACK side - it carries nothing, it just falls into
// the U - so the belt leaves the pulley the moment its tension goes, and the
// engaged arc is only what the geometry gives. Falling on the outboard side,
// that arc is 90 - alpha: 72 degrees with the pen at the top right of the
// area, and 10 at the bottom left. Half a tooth of sixteen.
//
// One 623ZZ per pulley - the same bearing as the magazine's three rollers -
// placed INBOARD of it and level with its axis. It holds the belt in mesh
// past the point where the tension stops, so the arc runs from where the
// belt arrives, round the bottom, to the idler: 108 to 170 degrees, five to
// seven teeth.
//
// This is a monotone trade and it is worth stating: the further round the
// idler sits, the more wrap and the further INBOARD the belt then falls. The
// fall lands at x = AXIS_DX/2 - PULLEY_D/2 = 39,7, and that is 4,5 mm inside
// the rear disc's own radius. See the open check at the end.
IDLER_D        = 10.0;    // [S] 623ZZ, the same part as the rollers
IDLER_W        =  4.0;
IDLER_PIN_D    =  3.0;
// [S] Mural's own spacing, measured out of its STEP. At 10,85 the bearing's
// surface lands 0,11 mm inside where the belt's back wants to be, so it is a
// pressure roller with a little preload and not a loose guide.
IDLER_AT       = 10.85;
IDLER_POLAR    = 90;      // from +z towards +x, for the LEFT pulley: inboard
// [D] The shallowest belt there is: pen at the top right of the area, so the
// left belt runs almost across. It is the worst case for the wrap.
BELT_ALPHA_MIN = 18;
// [D] And the steepest: pen at the bottom left, the left belt almost vertical.
BELT_ALPHA_MAX = 80;

function idler_xz(sx) = [sx * (AXIS_DX / 2 - IDLER_AT), 0];
// Where the belt's back sits once it is seated on the pulley's teeth.
function belt_back_r() = PULLEY_D / 2 + (BELT_T - BELT_TOOTH_H + BELT_PLD);
// Direction from a pulley towards its anchor, for a belt at `alpha` above
// the horizontal, and the wrap the idler then forces.
function belt_dir(alpha) = atan2(-cos(alpha), sin(alpha));
function belt_wrap(alpha) = ((belt_dir(alpha) - 90) - IDLER_POLAR + 720) % 360;
// What the same belt gets with no idler at all, falling on the outboard side.
function belt_wrap_bare(alpha) = 90 - alpha;
// Where the slack run falls, once the idler has held the belt round to it.
function belt_pinch_x() = AXIS_DX / 2 - PULLEY_D / 2;

// [D] And then it does NOT fall from there. The run after the pulley is
// slack - nothing but its own weight is in it - so a plain chute on the
// motor carrier catches it and lets it slide outboard, past the magazine,
// before it hangs free. That is why the idler may stay where the wrap is
// best. The chute is part of the motor carrier (PLAN 7.8); what lives here
// is the path it has to deliver, because that is what the checks are
// written against.
// [D] 68, not 60. The shell's rear section stands at +-61 and the slack run
// has to fall OUTSIDE it: 60 would have put the belt inside the enclosure for
// 110 mm. The chute gets flatter for it, 54 deg to 45, and 27 is the limit.
// 72 and not 68: at 68 the chute crossed the shell's top-outboard corner
// 1,2 mm INSIDE the wall. The chute is the thing that sets this number, not
// the belt - the belt only needs to clear the wall, the chute has to carry
// it past the corner with its own 2,5 mm of material. 42,9 deg, against 35.
BELT_DROP_X    = 71.0;    // where the free fall ends up
// [D] -48 and 57 deg, not -30 and 43. The chute has to get past the OUTER
// motor bolt's post at (60,25 / -15,5), and the only way past it is under:
// over it would need 21 deg, and 35 is where a belt stops sliding. 57 clears
// the post by 1,4 mm. It then crosses the shell's wall rather than clearing
// it - steeper means lower at x 61, and there is no angle that does both -
// so the wall gets a window, the way it already has one for the plunger's
// servo and six holes for the motor posts. PLAN.md 7.15.
BELT_CHUTE_Z   = -48.0;   // and where it leaves the chute
// Steep enough that a limp belt slides: ABS on rubber wants more than about
// 27 degrees from the horizontal, and this is measured the same way.
function chute_angle() = atan(-BELT_CHUTE_Z / (BELT_DROP_X - belt_pinch_x()));
// |x| of the belt at a given height: down from the pinch, out along the
// chute, then straight down.
function belt_path_x(z) =
    z >= 0 ? belt_pinch_x()
  : z <= BELT_CHUTE_Z ? BELT_DROP_X
  : belt_pinch_x() + (BELT_DROP_X - belt_pinch_x()) * z / BELT_CHUTE_Z;
// The worst corner of the three roller brackets against that path. Corners
// only - the path is piecewise linear, so an edge could in principle be
// closer, but not by more than the kink is deep.
function belt_vs_rollers() =
    min([for (a = ROLLER_ANGLES, u = [-1, 1], v = [-1, 1])
        let(x = ROLLER_AT * sin(a) + u * ROLLER_FOOT_W / 2 * cos(a)
                                   - v * ROLLER_FOOT_L / 2 * sin(a),
            z = CAR_Z + ROLLER_AT * cos(a) - u * ROLLER_FOOT_W / 2 * sin(a)
                                           - v * ROLLER_FOOT_L / 2 * cos(a))
        belt_path_x(z) - abs(x) - BELT_T / 2]);

// ------------------------------------------------------------- the stifts ---

PEN_D          = 10.0;    // [D] 9,5 - 10 mm shafts, and that is the problem
SLEEVE_BORE    = 12.1;    // [D] the sleeve's bore: the GUIDE, not a fit on the
                          // pen. It takes the rings below, not the shaft.

// ------------------------------------------------------- the guide rings ---
//
// [D] The machine never touches the pen. It touches an adapter set that is
// specific to the pen and identical to the machine: the collar at the back,
// which sets the tip's protrusion and is what the plunger pushes, and two
// guide rings inside the sleeve, which are what actually slides.
//
// Why not the shaft itself. Pens are 9,5 to 10 mm, so a bore that takes the
// biggest rattles in the smallest - 0,9 mm, which over the 48,5 mm of guide
// is 1,06 degrees and, because the tip stands only 6 mm out in front of the
// bore, still just 0,11 mm at the tip. That is not what decides it. What
// decides it is that a 48,5 mm printed bore held to a sliding fit is the
// hardest thing on this part to print, and if it comes out tight the pen
// binds: the return spring has 1,57 N while the pen is down and only 0,41 N
// for the last millimetre of the stroke, and that is the whole budget.
//
// With rings, the fit moves off the 47,5 cm3 printed drum and onto a 0,5 cm3
// turned part: print the magazine, measure what the bore actually came out
// at, and make the rings to it. The bore no longer has to be straight over
// its whole length either, because only two 6 mm bands ever touch it.
//
// They are bonded, not clamped - there is no room for a grub screw at this
// size - and they are set once per pen, like the collar's protrusion. POM or
// PTFE on ABS, which is also where MU_PEN comes down from 0,30 to 0,20.
//
// The ring sets the bore, not the other way round. A ring between a ⌀10 pen
// and the old ⌀10,4 bore would have had a 0,15 mm wall, which is foil and not
// a part - the first draft of this had exactly that, and the chamfers ate the
// whole of it. A ring needs 1,0 mm of wall, so ⌀12 over a ⌀10 pen, so the
// bore goes to 12,1. The sleeve keeps its ⌀15,4: its wall drops from 2,5 to
// 1,6 mm, which is plenty for a tube carrying 0,15 N, and nothing outside the
// sleeve moves - PLATE_R, the rollers, the lobe and the pads all stay.
RING_OD        = 12.0;    // [D] 1,0 mm of wall over the biggest pen
RING_W         =  6.0;
RING_CHAM      =  0.6;    // lead-in at both ends, so it cannot dig in
RING_AT        = [8.0, 40.0];   // from the pen's tip, both inside the bore
                                // at both ends of the 7 mm stroke
// What the rings sweep about the magazine axis. The shafts sweep r 31 to 42;
// the rings make it 30,5 to 42,5, and that half millimetre is not free - see
// ROLLER_FOOT_L.
function ring_sweep()  = CAR_R + RING_OD / 2;
PEN_LEN_SHORT  = 90.0;    // [D] the short pens
PEN_LEN_LONG   = 130.0;   // [D] the long ones; the tail may stand out behind
// [D] 7, not 5: a retracted tip has to clear the back of the chassis plate,
// which sits at y = 5. Only the working pen ever comes in front of it.
PEN_LIFT       = 7.0;
PEN_CL         = 0.5;     // [D] clearance added to the shaft for every check

// ---------------------------------------------------- the pen's own height ---
//
// [D] PEN_DROP is how far the working pen sits below the line of the pulley
// axes. Mural has 0: the pen is exactly the midpoint, and that is the one
// assumption the whole kinematic model rests on.
//
// It cannot stay 0 for a magazine. The working pen must return to (0, *, 0),
// which lies in the middle of the 47 mm gap between the two motor bodies, and
// any circle through that point either stays inside the gap - which caps the
// pitch radius at about 17 mm - or drives the other pens straight through a
// motor on the way round. See the report that scribbler_geometry.scad prints.
//
// In the firmware this is one line. Kinematics measures _dp from the pen up to
// the belt tangent line and _dm from that tangent line down to the centre of
// mass, and torque() balances about the tangent line's midpoint - so only _dp
// knows where the pen is:
//     _dp = q + geometry.penBelowAxes;
// _dm, _dt and the whole torque balance stay as they are, and the reference
// table keeps covering the firmware at penBelowAxes = 0.
PEN_DROP       = 40.0;

// ---------------------------------------------------------- the magazine ----

PEN_COUNT      = 4;       // [D] four colours
SLEEVE_OD      = 15.4;    // [D] unchanged; the wall is 1,6 round SLEEVE_BORE
// [D] CAR_R is squeezed from both ends: the index drive needs CAR_R - PEN_OR of
// free core (see GEN_R below), and PLATE_R = CAR_R + SLEEVE_OD/2 may not leave
// the belt corridor. 36,5 is the only millimetre that satisfies both.
CAR_R          = 36.5;    // [D] pitch radius of the magazine
PLATE_R        = CAR_R + SLEEVE_OD / 2;
PLATE_T        =  6.0;    // [D]
PLATE_FRONT_Y  =  6.0;    // [D] front guide, 1 mm behind the chassis plate
// [D] The rear guide lives in the 9 mm between the belt plane and the motors.
PLATE_REAR_Y   = 42.5;

// The magazine hangs below its working station, so the added mass lowers the
// centre of mass instead of raising it - see the artifact, Befund 2.
CAR_Z          = -PEN_DROP - CAR_R;   // axis height
CAR_AXIS       = [0, CAR_Z];          // (x, z)

// Station 0 is the working station, at the top of the pitch circle.
function station_angle(i) = i * 360 / PEN_COUNT;
function station_xz(i, rot = 0) =
    let(a = station_angle(i) + rot)
    [CAR_R * sin(a), CAR_Z + CAR_R * cos(a)];

// Straight-line distance between two neighbouring stations, at any radius
// about the magazine axis. Whatever sits on every station - a collar, a
// spring seat, an arm - has to fit inside it, so this is what the station
// count costs, and it is why the checks below may not carry a literal four.
function station_chord(r) = 2 * r * sin(180 / PEN_COUNT);

// --------------------------------------- parts drawn in the bot's x/z plane ---
//
// A plate whose 2D profile is drawn with the bot's z as its own y, and then
// extruded towards the room, has the frame (bot x, bot z, bot y). That is
// LEFT handed - swapping two axes is a reflection - so no rotation maps it
// onto the bot, and placing it with rotate([-90,0,0]) silently turns it
// upside down. Found on 2026-11-23 by looking at assembly.scad: the chassis
// had its magazine lobe above the motors and its pen hole 40 mm above the
// axes instead of below.
//
// The rule, for every such part:
//   * the part carries ONE mirror([0,1,0]) around its whole body, and then
//     its own x/y IS the bot's x/z and its +z points into the room;
//   * it is placed with the same rotate([-90,0,0]) as everything else;
//   * the exported STL is the real part, because the mirror is inside it.
//
// And inside such a part a feature drawn on +y has to be turned by this, not
// by station_angle: rotate([0,0,a]) turns +y towards -x, while the stations
// run from +z towards +x. On a four-fold magazine getting this wrong is
// invisible - every bore still lines up - and shows only in which bore is
// station 0, which is the one the hall has to recognise.
function station_part_angle(i, rot = 0) = -(station_angle(i) + rot);

// ------------------------------------------------------- the index drive ----
//
// [D] One slot per station, one crank turn per step. The whole crank assembly
// has to stay inside the ring the pen shafts leave free, which is what sizes
// it:
//     GEN_A + GEN_CRANK + GEN_PIN_D/2 + GEN_RIM  <=  CAR_R - PEN_D/2 - PEN_CL
// and with a and r substituted that is R * tan(45 + 90/n) + 3 <= 31. The
// factor falls from 2,414 at n = 4 to 1,732 at n = 6: more slots make the
// drive SMALLER, and GEN_R = 11 is 98 % of what four slots allow. Four is the
// tightest this drive ever is.
GEN_N          = PEN_COUNT;            // one slot per station, always
GEN_R          = 11.0;                 // wheel radius = where the pin enters
// Neither of these is free. Tangential entry of the pin - the whole point of
// a Geneva - needs the crank arm perpendicular to the slot at the moment it
// enters, which fixes both from R and the slot count:
//     a = R / cos(180/n)      r = R * tan(180/n)
// At n = 4 the two collapse into R*sqrt(2) and R, and that is how they stood
// here until 2026-11-23: as the coincidence, not as the formula. The model
// then could not be asked what a fifth or sixth station would cost, because
// four was written into it as a number in four places. This was one.
GEN_A          = GEN_R / cos(180 / GEN_N);
GEN_CRANK      = GEN_R * tan(180 / GEN_N);
GEN_PIN_D      = 3.0;                  // steel pin
GEN_LOCK_R     = 6.5;                  // locking disc on the crank
GEN_RIM        = 1.5;                  // material around the pin
GEN_W          = 6.0;                  // face width
GEN_CL         = 0.25;                 // running clearance
GEN_GAP        = 0.5;                  // between the crank's two levels
// The wheel's plane. The crank's arm lies GEN_W + GEN_GAP behind it, so the
// drive as a whole needs from GEN_Y - GEN_W - GEN_GAP back.
GEN_Y          = PLATE_REAR_Y + PLATE_T + GEN_W + 2;

// Crank sits straight below the magazine axis: the motors are up and out from
// there, and the bottom of the bot is empty.
GEN_DIR        = 180;                  // degrees from +z, measured like a station
function crank_xz() = [GEN_A * sin(GEN_DIR), CAR_Z + GEN_A * cos(GEN_DIR)];

// ------------------------------------------------------------- the mast -----

// ------------------------------------------------- the printed magazine ----
//
// [D] The magazine is one printed part, not an assembly: two end discs joined
// by the pen sleeves themselves, a central hub and four webs. Printed standing
// on its axis, every bore comes out round and nothing needs support.
//
// The discs are built up from features rather than cut out of a solid one. A
// full disc of PLATE_R would be 37 cm3 each and the bot would carry 90 g of
// nothing - the magazine hangs 76 mm below the pulley axes, where mass is
// expensive.
// [D] 20, not 12. The flanged bushing's collar is ⌀16, so the hub's end
// face has to be at least that - 20 leaves 2 mm of face outside the flange
// to bear on, and 5 mm of wall round the ⌀10 seat. Nothing objects: the pens
// are at r 31, the arms start here, and the cone to the Geneva wheel gets
// shallower rather than steeper.
HUB_OD         = 20.0;    // between the discs, where there is room
// Behind the rear disc the hub has to pass through the Geneva wheel, whose
// slots bottom out at slot_bottom() = 4,56 from the axis. Hence the step.
// HUB_STUB_OD is gone with the stub: the Geneva wheel is part of the drum.
RIM_W          =  6.0;    // radial width of the rear disc's roller track
ARM_W          =  9.0;    // hub to sleeve, in each disc; also carries a magnet
WEB_T          =  2.0;    // the four webs that stiffen the cage
CHAMFER        =  0.6;

// ------------------------------------------------- the return spring ------
//
// [D] One per pen, between the rear disc and the collar: it is what pulls a
// pen back when the plunger lets go, and it is the only thing holding the
// three idle pens off the wall.
//
// It sits round the SLEEVE BOSS, not round the pen, and that is not a detail.
// A spring whose bore clears a 10 mm shaft needs De >= 12 with Di >= 10,8,
// so d <= 0,6 - and no stock range carries that. Sodemann's De 12,19 family
// starts at d = 1,70 (Di 8,79) and runs 8,5 to 31,6 N/mm where 0,17 is
// wanted: two orders of magnitude out, and it would not even pass over the
// pen. Round the boss, De 20 with d 1,0 gives 0,165 N/mm from an ordinary
// catalogue size, concentric with the pen and guided by the boss itself.
// Working lengths: 11,5 mm drawing, 18,5 mm retracted - see PLAN.md 7.4.
RET_DE         = 20.4;    // [S] catalogue De 20,32 (0,800") plus tolerance
RET_DI         = 17.6;
RET_L0         = 21.0;
RET_RATE       =  0.165;  // N/mm; 1,57 N drawing, 0,41 N retracted
// [D] A REQUIREMENT on the spring, not a measurement: the plunger's float has
// to fit in front of it. The pad may travel PLU_FLOAT forward of nominal, and
// there the gap is ret_gap_draw() - PLU_FLOAT = 6,5 mm, so the spring has to
// go solid shorter than that. At De 20,4 it means few thick coils rather than
// many thin ones - 4,2 mm at d = 0,8 even at today's 0,165 N/mm - so it costs
// nothing, but it has to be asked for when the spring is ordered.
RET_SOLID      =  5.5;    // [D] block length the spring may not exceed
RET_SEAT_D     = 22.0;    // flange on the rear sleeve boss, the spring's seat
// [D] 1,5 and not 2,0, and ONLY on the rear face. The flange reaches r 47,5,
// which is 3,3 mm past the roller track at PLATE_R - so every millimetre of
// it that is not behind the rollers is a collision. Drawn through the whole
// 6 mm plate it swept the three bearings away four times per revolution;
// found 2026-11-23 in the assembly view. 1,5 mm leaves the bearing 4,0 mm of
// track and 0,5 mm of air, and 1,5 mm of ABS under 1,57 N over a 3,3 mm
// overhang is not the part that will break.
RET_SEAT_T     =  1.5;
RET_LIP        =  1.0;    // depth of the seat turned into the collar's face
// [D] The sleeve boss carries on behind the rear disc as a spigot this long,
// so the spring is guided over its whole travel and cannot buckle off the
// seat. It lengthens the pen's rear guide at the same time, for nothing.
RET_GUIDE      =  6.0;

// --------------------------------------------------------- the bayonet -----
//
// [D] What stops a pen going backwards. The return spring pushes it that way
// and its reaction is on the rear disc, so without this there is no face
// behind the collar at all and a pen simply walks out - found 2026-11-23,
// PLAN.md 7.11.
//
// Two lugs per station, standing back from the rear disc and hooking inwards
// over the collar's rim. They are part of the DRUM, so they turn with the
// collars and the index drive sees no friction from them whatsoever - which
// is the whole reason this and not a fixed ring. A fixed ring would also have
// had nowhere to be held from: at the collars' radius it cannot be supported
// from inside, because the pens' own tails sweep r 31...42 at that depth.
//
// Why lugs and not one plate on the drum: a part that must both PASS and HOLD
// a ⌀24 collar at r 36,5 needs material inside r 24,5 or outside r 48,5, or
// its opening cuts it into four arcs. Inside is the index servo at r 27,8;
// outside there is 1,5 mm to the plunger rail. Two lugs per station have no
// such problem - each is rooted in the rear disc and nothing has to close
// round anything.
//
// The lugs sit TANGENTIALLY beside the pen, not radially: radially inwards is
// the crank's quadrant and radially outwards is the band r 43...48,5 the
// plunger's pad works in. Tangentially they are clear of both, and they are
// clear of the return spring (De 20,4) because they start outside r 13.
BAY_N          =  2;      // lugs per station, opposite each other, so the
                          //   collar is loaded symmetrically and a quarter
                          //   turn locks it
BAY_T          = 15.0;    // tangential offset of a post's centre from the pen
BAY_W          =  4.0;    // tangential width of post and shoe
BAY_D          =  3.0;    // radial depth of post and shoe, about CAR_R
BAY_HOOK       =  9.0;    // how close the shoe reaches to the pen's axis;
                          //   COLLAR_OD/2 - this is what carries the spring
BAY_SHOE_T     =  3.0;    // the shoe's thickness, along y
BAY_CL         =  0.5;    // clearance of the notch round the shoe
BAY_NOTCH_W    =  5.0;    // the notch in the collar, radial width

// The post starts behind the spring's seat flange and the shoe's front face
// is exactly where the collar's rear face is when the pen is fully back. That
// is what makes PEN_LIFT a real number rather than an assumption.
function bay_y0()      = PLATE_REAR_Y + PLATE_T + RET_SEAT_T;
function bay_face()    = COLLAR_Y + PEN_LIFT + COLLAR_W;
function bay_outer_r() = norm([BAY_T + BAY_W / 2, CAR_R + BAY_D / 2]);
function bay_overlap() = COLLAR_OD / 2 - BAY_HOOK;
/** How much of the spring's seat the two notches cut away, in degrees. */
function notch_arc()   = 2 * BAY_N * asin(BAY_NOTCH_W / RET_DE);

// [D] One magnet per station in the rear disc's back face, one of them turned
// over so the firmware can tell station 0 from the rest. At radius 25 the
// pocket would leave 0,8 mm to the sleeve boss; 22 keeps it on the arm with
// 2 mm of wall on either side.
MAGNET_D       =  5.0;
MAGNET_H       =  3.0;
MAGNET_R       = 22.0;

// [D] The hub ran straight on the mast: a printed ⌀5,4 bore on a ⌀5 tube,
// 0,4 mm of diametral play over 44 mm. Friction was never the problem - 0,9
// N*mm at the wheel, 2,1 at the crank against 147 - the play was. The rear of
// the magazine is held tightly by the three rollers, so all 0,4 mm of it come
// out at the FRONT disc, which is the one that guides the working pen's tip.
//
// Two sintered bronze bushings, one in each end of the hub, take that to
// about 0,03 mm for two stock parts. Ball bearings buy nothing here: MR105 is
// ⌀10 outside and would force HUB_OD to 14, for a load of 1 N and four turns
// per pen change.
//
// The price is that the mast now has to be a size, not just a tube. A drawn
// ⌀5/⌀3 tube does not hold h8. Either a precision tube - and the index
// servo's lead keeps running inside it - or ⌀5 ground rod with the lead
// outside. Open, PLAN.md 7.8.
MAST_OD        = 6.0;     // [S] stainless tube 6 / 4, so the lead stays inside
MAST_BUSH_OD   = 10.0;    // [S] flanged plain bearing 6 x 10 x 8
MAST_BUSH_L    =  8.0;
MAST_BUSH_FL_D = 16.0;    // [S] its collar
MAST_BUSH_FL_T =  2.0;
MAST_FREE      =  7.0;    // the bore between the bushings, touching nothing

// [D] Both collars sit RECESSED in the hub, facing each other, bearing on a
// shoulder rather than standing proud on the hub's end faces. Proud at the
// front they would be at y 4 to 6, which is inside the chassis plate; proud
// at the back there is no face to bear on at all, because the hub does not
// end there - it runs straight on into the support cone and the Geneva
// wheel. A ⌀16,6 counterbore leaves 1,7 mm of wall in a ⌀20 hub, so the
// bearings go in from each end and seat on their own shoulders.
MAST_BUSH_SEAT = MAST_BUSH_FL_D + 0.6;

// [D] The chassis's mast root is only a token now - the plate's own 3 mm
// plus half a millimetre of boss. It does not need more: the mast is held
// again at its far end by the core bracket's clamp, so it is a beam on two
// supports and not a cantilever, and more boss would run into the front
// disc, whose hub is now ⌀20 and starts at y = 6.
MAST_ROOT_H    =  0.5;    // boss standing off the chassis's back face
// [D] 4, not 3. Three AWG28 wires pack into a circumscribed 2,80 mm and a
// ⌀3 bore left 0,199 mm of that - true as a drawing and useless as a job,
// because they have to be PULLED 83 mm through it. A ⌀6 x 1 tube is as much
// a stock size as 6 x 1,5 and costs 14 % of the bending stiffness, on a beam
// that carries 15 g. Nothing else reads this number: the bushings and the
// hub's bore are all on the OD.
MAST_ID        = 4.0;
// MAST_Y0 lives with the chassis, below: it needs CHASSIS_Y, and OpenSCAD
// reads top-level assignments in order.
// [D] The split clamp on the bracket's front face, and the tube's end
// standing out behind it. Both here and not in core.scad, because MAST_Y1 is
// set to match them and because the lead has to leave the bore through that
// overhang - two files holding one dimension is how that goes unnoticed.
CORE_CLAMP_OD  = 12.0;
CORE_CLAMP_L   = 14.0;
MAST_Y1        = 86.5;

// [D] Depths behind the magazine, in order: the Geneva wheel shares its plane
// with the crank's locking boss, the crank's arm plate lies behind both, and
// the servo is screwed to a plate behind that with its horn on the arm.
CRANK_ARM_Y    = GEN_Y + GEN_W + GEN_GAP;      // 63,0
SERVO_PLATE_Y  = CRANK_ARM_Y + GEN_W;          // 69,0
SERVO_PLATE_T  =  3.5;
HALL_Y         = 50.0;    // 1,5 mm in front of the magnets' faces
HALL_ANGLE     = 90.0;    // clear of the crank, which hangs straight below
HUB_WALL       = 1.0;     // [D] printed bore straight on the tube

// [D] The rollers run on the rim of the rear plate, not on its face: a roller
// lying on the face would reach inwards over the pen shafts. On the rim they
// are outside PLATE_R by their own radius, which the shell has room for -
// the rear plate is already behind the belts, where width is free.
ROLLER_N       = 3;       // 623ZZ
ROLLER_R       = 5.0;     // flange radius
ROLLER_W       = 4.0;     // [S] 623ZZ is 3 x 10 x 4
ROLLER_AT      = PLATE_R + ROLLER_R;   // axis distance from the magazine axis
ROLLER_ANGLES  = [45, 165, 285];       // clear of the stations
ROLLER_FOOT_W  = 26.0;    // the bracket's foot, tangential; a check needs it
// [D] The post that carries it, standing off the plate's back face. In the
// config and not in shell.scad because the lead channel's clearance is
// checked against it: a dimension used in two files is a bug.
ROLLER_POST_D  =  9.0;
// [D] 12 and not 14. At 14 the foot's inner edge sits at r 42,2, which is
// 0,2 mm off the circle the pen shafts sweep - and nothing checked it. The
// guide rings sweep to 42,5, so at 14 they would have cut into it. 12 leaves
// 0,7 mm and still puts 1,5 mm of material round the ⌀9 post.
ROLLER_FOOT_L  = 12.0;    // and radial
function roller_foot_inner() = ROLLER_AT - ROLLER_FOOT_L / 2;
/** Where each bracket's foot plane sits. The shell picks it up, the bracket
 *  is placed on it, and the ring board has to get out of its post's way. */
function roller_foot_xz(i) =
    let(a = ROLLER_ANGLES[i])
    [ROLLER_AT * sin(a), CAR_Z + ROLLER_AT * cos(a)];
function roller_foot_y() = ROLLER_Y0;

// [D] The bearing runs on the FRONT of the track, its front face flush with
// the disc's. Behind it is the spring seat; in front of it is 1,5 mm to the
// belt plane, which is all there is.
function roller_bearing_y() = PLATE_REAR_Y;

// [D] The bracket mounts in FRONT of the rim, not behind it. Behind it is
// where the collars travel - r 23,5 to 48,5 at y 60 to 74 - and a bracket
// reaching back to 53,5 put its post 0,8 mm inside that sweep. Pulled to the
// front the bracket ends at the rim's back face and the whole depth behind
// the magazine belongs to the collars and the plunger.
ROLLER_Y0      = 37.5;    // the foot plane the shell has to provide
ROLLER_Y1      = PLATE_REAR_Y + PLATE_T + 0.5;   // rearmost of the bracket

// --------------------------------------------------------- the chassis -----
//
// [D] There is no clamshell. Everything hangs off one plate in the x/z plane
// right at the front, and that works because the depth band y = 0 to 6 is the
// only one that is free across the whole width: the belts near the bot are at
// y > 35, the pulleys start at 27, the motors at 50. So the chassis may be as
// wide as Mural's shell without ever meeting a belt, which no plate further
// back could be.
//
// Depth budget at the front, and it is the tightest part of the whole bot:
//     0 .. 2   the three pads that slide on the wall
//     2 .. 5   the chassis plate
//     5 .. 6   clearance
//     6 ..     the magazine's front disc
PAD_H          =  2.0;
CHASSIS_Y      =  2.0;    // front face of the plate
CHASSIS_T      =  3.0;
MAST_SEAT_WALL =  1.0;    // [D] plate left in FRONT of the mast's blind seat,
                          //   so the one opening in the front face is the
                          //   pen's. Defined here because MAST_Y0 needs it
                          //   and OpenSCAD reads top-level assignments in
                          //   order: forward references are silently undef.
// [D] 3, not 0. The mast used to run to the wall plane through an open hole
// in the plate; its seat is blind now, so it starts MAST_SEAT_WALL behind
// the plate's front face and the front of the bot has one opening, the pen's.
MAST_Y0        = CHASSIS_Y + MAST_SEAT_WALL;

// --------------------------------------------- the mast's foot, and why ----
//
// [D] The socket is 2,5 mm deep and that is not an oversight to be fixed - it
// is the whole depth budget. The magazine's front disc starts at y 6 and its
// hub is ⌀20, so inside r 44 the plate's back face has 0,5 mm of headroom and
// nothing may stand off it. Everything the foot does has to happen inside the
// plate's own 3 mm.
//
// Which rules out the obvious answer. A radial grub screw wants ⌀3 plus wall
// in a plate that is 3 thick, and even if it fitted, the key would have to
// reach it through 40 mm of plate to the outer edge: there is no access
// anywhere inside r 44, because the drum covers it. A bayonet wants 2,2 mm
// for the pin's axial leg alone, before any travel; a circlip wants the
// 0,5 mm of headroom that does not exist. So the foot gets anti-rotation
// from a NOTCH, and the notch is the same feature as the lead's way out:
//
//   - the lead channel crosses the socket as a slot MAST_LEAD_W wide, and
//     only on the side it leaves on, so 273 deg of the bore still locates
//     the tube - a cylinder in a C of more than 180 deg is held;
//   - the tube's end is sawn open on that side, two cuts MAST_NOTCH_W apart
//     and as deep as the seat, down to the axis: the lead turns out of the
//     bore through the opening, and the two horns that are left bear on the
//     channel's walls. That is the torque path.
//
// Why it needs any at all: the core bracket carries the index servo and is
// held by the mast ALONE. Nothing else reaches it - the pen shafts sweep
// r 31..42 at every angle over their whole length (to y 137 with the long
// pens), and the drum's discs are hub-plus-arms, so no fixed part can come
// forward through them either. The servo's reaction is a free couple about
// the mast axis, and a round shaft in a round bore transmits no torque: as
// drawn before this, only friction from the group's own weight moment held
// it - foot_friction(), about 5 N*mm, against 2,1 N*mm to index (PLAN 7.4)
// and 147 at stall. foot_stress() reports what the notch takes instead.
//
// Axial is a separate job and the plate cannot do that either. The mast is
// bonded in with retaining compound: 47 mm2 of ⌀6 x 2,5 joint, 1,1 kN at
// 25 MPa. That is honest rather than lazy - nothing ever services this part.
// The magazine slides off over it, the bracket unclamps, and the lead pulls
// out through the bore.
//
// [D] And it settles the open question in PLAN 7.8: the mast MUST be hollow.
// The lead has no other way out of the core - the annulus is swept for the
// pens' whole length and the discs are arms - so a ⌀6 precision tube it is,
// not ground rod with the lead outside.
MAST_LEAD_D    =  1.3;    // [S] one servo wire, AWG28 with insulation
MAST_LEAD_W    =  4.2;    // channel in the plate's back face, and the notch
MAST_NOTCH_W   =  4.0;    // filed across the tube's end, 0,2 under the slot
// [D] 90 deg - straight out to the +x side at the magazine's own height. The
// obstacles on the plate's back face inside the lobe are the pen hole (0),
// the plunger's feet (0), the roller posts (45, 165, 285), the two low pads
// (135, 225) and the board's five standoffs (60, 120, 180, 240, 300). The
// widest free sector of that list is 60..120, and its middle is 90. The
// board's own connector has to come to it, which is a constraint on a layout
// that does not exist yet - so it is written here, where the layout will
// read it.
MAST_LEAD_ANGLE = 90.0;
// [S] What really hangs off the socket: bracket 0,9 + crank 0,8 from their
// STLs, plus a 9 g FS90R and a gram of pin and screws. The mast and the
// Geneva wheel are in the same row of the mass budget and neither loads the
// foot - the wheel is part of the drum and the mast is the beam itself.
CORE_HANG_G    = 11.7;
MU_SOCKET      = 0.40;    // steel on printed ABS, dry
FS90R_STALL    = 147.0;   // [S] N*mm at 4,8 V

function mast_seat_len() = CHASSIS_T + MAST_ROOT_H - MAST_SEAT_WALL;
/** The channel's depth is not a number of its own: its floor is the seat's
 *  floor and its roof is the plate's back face, so it is whatever is left
 *  of the plate. 2,0 mm today. */
function mast_lead_t()   = CHASSIS_T - MAST_SEAT_WALL;
/** Where the channel starts and ends, as radii from the magazine axis. It has
 *  to end OUTSIDE the drum's rim, because that is where the lead can leave
 *  the 1 mm gap behind the plate, and inside the board's hole so it does not
 *  come up under the board. */
function mast_lead_r1() = PLATE_R + 1.0;
function mast_lead_xz(r) = [r * sin(MAST_LEAD_ANGLE),
                            CAR_Z + r * cos(MAST_LEAD_ANGLE)];
/** Three round wires in a round bore: the circumscribed circle of three
 *  touching circles is d * (1 + 2/sqrt(3)). */
function lead_bundle_d() = MAST_LEAD_D * (1 + 2 / sqrt(3));
/** The two horns the saw cuts leave on the tube's end, and what they take.
 *  A horn's flank runs from the axis out to where the OD crosses the cut, and
 *  the torque is a couple on the channel's two walls with lever
 *  MAST_LEAD_W / 2 each, so the force per horn is t / MAST_LEAD_W. */
function mast_ear_x()    = sqrt(pow(MAST_OD / 2, 2) - pow(MAST_NOTCH_W / 2, 2));
function mast_ear_area() = mast_ear_x() * mast_seat_len();
function foot_stress(t)  = t / MAST_LEAD_W / mast_ear_area();
/** How much of the bore is left to locate the tube once the channel has cut
 *  across it: a C of more than 180 deg holds a cylinder, and this is 273. */
function mast_seat_arc() = 360 - 2 * asin(MAST_LEAD_W / (MAST_OD + 0.1));
/** What a plain round socket had instead: friction, from the bending moment
 *  the hanging core group presses into the socket wall with. */
function foot_normal()   = CORE_HANG_G / 1000 * 9.81
                           * (SERVO_PLATE_Y - MAST_Y0) / mast_seat_len();
function foot_friction() = foot_normal() * MU_SOCKET * MAST_OD / 2;
CHASSIS_R_LOW  = 50.0;    // the lobe round the magazine; carries the roller posts
CHASSIS_X_MID  = 48.0;    // the body between magazine and motors
CHASSIS_X_WING = 66.0;    // out to the motors' mounting holes
// [D] 40, not 88. The board used to need 60 mm of plate above the motors;
// the ring hangs round the carousel instead, so all the body still has to do
// up here is carry the third wall pad.
CHASSIS_TOP    = 40.0;
CHASSIS_SPOKE  = 10.0;    // width of the four arms in the lobe
CHASSIS_RIM    =  7.0;    // radial width of the lobe's rim
PEN_HOLE_D     = 13.0;    // the working pen, with room for the station's play

// [D] Wall pads: three of them, so the bot cannot rock. Two low, one at the
// top, all clear of the pen and of the belts.
//
// The two low ones sit ON the lobe's rim, between the roller posts. They used
// to be at (+-38, -118), which is r 56,3 from the magazine axis against a
// lobe of 50: they stood on air, 6,3 mm off the end of the plate. Found
// 2026-11-23 in the assembly view, where they are two blue discs with nothing
// behind them. Putting them back on the rim costs 10 mm of stance and gains a
// closed ring behind each pad, which a 3 mm tab reaching out to r 56 would
// never have given.
PAD_ANGLES = [135, 225];                          // between the roller posts
PAD_R      = CHASSIS_R_LOW - CHASSIS_RIM / 2;     // 46,5, the rim's centre line
PAD_AT = concat([for (a = PAD_ANGLES) [PAD_R * sin(a), CAR_Z + PAD_R * cos(a)]],
                [[0, 32]]);
PAD_D  = 10.0;

function pad_r(i) = norm([PAD_AT[i][0], PAD_AT[i][1] - CAR_Z]);
// The smallest angle between a pad and a roller post, as a chord on the rim.
function pad_to_post() =
    min([for (a = PAD_ANGLES, b = ROLLER_ANGLES)
            2 * PAD_R * abs(sin((a - b) / 2))]);

// ---------------------------------------------------------- the shell ------
//
// [D] The plate grows a wall and a lid, and the motors stay outside it. Three
// reasons for that last part, in order: the belt corridor (above the pulley
// axes nothing may cross x = +-44,75 near the belt plane, so a wall that
// reached the motors would have to pinch to 89,5 mm wide and open out again
// behind them - a waist, and an overhang however it is printed); heat, since
// a NEMA 17 packed in ABS has nowhere to put it; and that every machine of
// this kind leaves them out. What the shell covers is the MECHANISM: the
// carousel, the collars, the index drive, the plunger and the board.
//
// Measured on 2026-11-24, which is what the numbers below come from:
//     mechanism   x -56,7 .. +48,2   y   0..137   z -133,2 ..   -6,5
//     board       x -66,0 .. +66,0   y  11.. 17   z -144,5 ..  -32,5
//     motors      x -65,9 .. +65,9   y  27.. 72   z  -21,1 ..  +21,1
// The mechanism is far narrower than the bot: width and the bottom edge come
// from the BOARD, the top from the MOTORS. So the shell is wide only where
// the board is - a bay at the front, y 5..28 - and narrow behind it, which is
// what lets the slack belt fall outside it at the belt plane.
SHELL_T        =  2.5;    // [D] wall; 300x300 enclosed and ABS, so one piece
SHELL_BAY_X    = 69.5;    // half width of the front bay: board 66 + 1 + wall
SHELL_BAY_Y    = 28.0;    // how far back the bay reaches; the belt plane is 38
SHELL_BAY_RAMP =  8.5;    // 45 deg from the bay to the rear section, so the
                          //   outward-facing step prints without support
SHELL_X        = 61.0;    // [D] behind it: mechanism 56,7 + 1,8 + wall
// The top edge is a step, and it costs nothing because it is only the
// outline: printed front face down, this IS the first layer. In the middle
// the wall reaches over the plunger's rail; outboard it stops under the
// motors and their six posts stand outside the box altogether.
SHELL_TOP_MID  =  -1.0;   // top edge for |x| <= SHELL_TOP_X; rail ends at -6,5
// [D] 21, not 24. The motor bodies' inner faces are at x = +-23,605 and the
// wall would have stood 0,4 mm inside them - found by intersecting the two
// solids, not by any clearance, because no row knew the wall existed yet.
// 21 clears the motors by 2,6 and the plunger rail, which is 24 wide, by 6,5.
SHELL_TOP_X    = 21.0;    // outer face of the castle's two side walls
SHELL_TOP_OUT  = -24.0;   // outboard: under the motors, which reach -21,1
SHELL_BOT      = -148.0;  // the board's USB socket hangs to -144,5
SHELL_R        =  4.0;    // corner radius of the outline
SHELL_CABLE_D  =  8.0;    // the USB cable's way out, at x = 0

LID_Y          = 117.0;   // [D] the lid's inner face; the rail ends at 114
LID_T          =  2.5;
LID_HOLE_D     = 100.0;   // [D] not for the pens' tails, which need 90 - for
                          //   LOADING: a collar sweeps r 48,5 and the bayonet
                          //   is fed from behind. Long pens then stand 14 mm
                          //   out of it, which is how one sees what is loaded.
// -------------------------------------------------- the belt bracket -----
//
// [D] One per side, and a part of its own rather than a feature of the shell.
// The chute is a thin slab lying in the belt plane at y 38..45 and nothing
// is under it: in the shell, printed front face down, it would be an 18 mm
// bridge out over the pulley, and the gusset that would fix that lands in
// the pulley's hub. As its own part it prints lying on the ramp, where every
// surface supports itself.
//
// It carries the two things PLAN.md 7.10 asks for: the idler that holds the
// belt in mesh on the slack side, and the chute that leads the slack run out
// past the magazine to BELT_DROP_X. The motor itself is NOT on it - that is
// the shell's six posts - so this part takes no motor load at all, only the
// idler's 0,11 mm of preload and the weight of a hanging belt.
//
// Why the pin is a cantilever: the idler sits at x 33,9 and the pulley's hub
// is x 34,75..54,75 over y 27..49, so nothing may reach the pin's station
// from outboard at the belt plane. The boss therefore stands in FRONT of the
// pulley, which starts at y 27, and the pin reaches back from there.
BBR_T          =  3.0;    // webs and legs
BBR_CH_W       = BELT_W + 1.4;   // the chute's channel, belt is 6
BBR_CH_WALL    =  1.6;    // its two flanges
BBR_CH_T       =  2.5;    // material under the running surface
BBR_PIN_L      = 18.0;    // the idler pin's cantilever, from its boss
BBR_BOSS_H     =  7.0;    // plate bosses, so a 5 mm insert fits in 3 mm plate
BBR_BOSS_D     =  8.0;
// [D] Both feet ABOVE z = -24, which is where the shell's box begins: a leg
// at z -26 stood inside the wall. And both on x 48, clear of the inner motor
// post at 24,75..33,75 and the outer at 55,75..64,75, with the upper one at
// z +16 so it misses the pulley's ⌀20 hub by 2.
BBR_BOLTS      = [[48, -16], [48, 16]];    // per side, on the plate, + x
BBR_CH_IN      =  3.0;    // how far out the chute starts from the pinch, so
                          //   its lip does not touch the idler's bearing
BBR_Y1         = 45.0;    // the chute's back face; the pulley ends at 49

function bbr_y0()      = CHASSIS_Y + BBR_BOSS_H;          // 9, the legs' feet
function bbr_pin_y0()  = BELT_Y + IDLER_W / 2 - BBR_PIN_L;  // the boss's face
/** The chute's line in x/z, from where the belt leaves to where it falls. */
function bbr_chute() =
    let (a = [belt_pinch_x(), 0], b = [BELT_DROP_X, BELT_CHUTE_Z],
         u = (b - a) / norm(b - a))
    [a + u * BBR_CH_IN, b];

LID_BOLTS      = [[-55, -142], [55, -142], [-55, -86], [55, -86],
                  [-55, -30], [55, -30], [-16, -8], [16, -8]];
// [D] A lip on the lid, not a flat joint. Eight M3 round a 122 x 147 plate
// leave spans of 56 mm, and a 2,5 mm ABS plate over that span is a spring -
// it would stand off the wall between the screws and the box would be shut
// only where it is bolted. The lip drops inside the wall and takes that
// over: the joint is then closed everywhere and the screws only hold it on.
// It is interrupted at each boss, because the bosses are already there.
LID_BOSS_L     =  8.0;    // the insert bosses' length, from the lid's face
LID_LIP        =  3.0;    // how far it reaches into the wall
LID_LIP_W      =  2.0;    // its own thickness
LID_LIP_CL     =  0.3;    // a printed sliding fit, not a press fit

// [D] The bayonet wants a detent: 0,41 N of return spring will not hold a
// collar against a knock. A nib on the shoe's bearing face, 0,4 mm proud,
// that the collar has to lift over - 0,4 mm of extra spring is 0,07 N, and
// on a 30 deg ramp at r 10,5 that is 2,5 N*mm of resisting torque. Weak, and
// the honest place to settle it is a printed pair, not this file.
BAY_NIB_H      =  0.4;
BAY_NIB_W      =  1.5;

// [D] The plunger's servo hangs off the rail's +x side and has to cross the
// castle's wall - it cannot not: the castle is only as wide as the rail plus
// its walls, and the servo is 28 mm of body beyond that. So it goes THROUGH,
// like the motor posts do, and the opening is written from the servo's own
// numbers so it cannot drift. Behind the motors there would have been room
// to widen the box instead, but the step would have had to rise 10 mm in the
// 8 mm of depth between the motors' rear face and the servo - an overhang
// steeper than 45 deg, which is the one thing this part must not have.
SERVO_WIN_CL   =  1.5;
function servo_win_y() = [PLU_SERVO_Y - MG90S[0] / 2 - MG90S_SHAFT_X - SERVO_WIN_CL,
                          PLU_SERVO_Y + MG90S[0] / 2 - MG90S_SHAFT_X + SERVO_WIN_CL];
function servo_win_z() = [CAR_Z + PLU_R - MG90S[2] / 2 - SERVO_WIN_CL,
                          CAR_Z + PLU_R + MG90S[2] / 2 + SERVO_WIN_CL];
// It crosses TWO walls, not one: the castle's side at x = 21 and the
// outboard top at z = -24, because the servo's body straddles both. The
// window therefore runs out to the servo's own far face.
function servo_win_x() = [SHELL_TOP_X - SHELL_T - 1,
                          PLU_RAIL_W / 2 + MG90S[2] + SERVO_WIN_CL];

/** Where the chute crosses the shell's side wall, and the window it needs
 *  there. z is taken at the wall's two faces; the half-height is the
 *  channel's own, plus clearance for the belt to move in it. */
BELT_WIN_CL    =  3.0;
function belt_win_z() =
    let (t = -BELT_CHUTE_Z / (BELT_DROP_X - belt_pinch_x()))
    [-(SHELL_X + 1) * t + belt_pinch_x() * t - BELT_WIN_CL - 4,
     -(SHELL_X - SHELL_T - 1 - belt_pinch_x()) * t + BELT_WIN_CL + 4];
function belt_win_y() = [BELT_Y - BELT_W / 2 - BBR_CH_WALL - BELT_WIN_CL,
                         BELT_Y + BELT_W / 2 + BBR_CH_WALL + BELT_WIN_CL];

// [S] M3 heat-set inserts: 4,0 mm bore, 5 mm deep, and they have earned it.
// Everything that used to carry its own number - the plunger rail's two
// blind holes were 4,2 - is on these two now.
INSERT_D       =  4.0;
INSERT_L       =  5.0;
INSERT_BOSS_D  =  8.0;    // 2 mm of wall round an insert
MOTOR_POST_D   =  9.0;    // [D] the six standoffs, plate y 5 to motor face 50
// [D] The boss round a plain M3 through the plate - the motors' three bolts
// each and the plunger rail's two feet. In the config because the lead
// channel is checked against it.
BOLT_BOSS_D    =  7.5;
MECH_X         = 56.7;    // [S] the mechanism's own half width, measured

/** The shell's outer outline at a given half width, in the bot's x/z. */
function shell_profile(hx) = [
    [-hx, SHELL_BOT], [hx, SHELL_BOT], [hx, SHELL_TOP_OUT],
    [ SHELL_TOP_X, SHELL_TOP_OUT], [ SHELL_TOP_X, SHELL_TOP_MID],
    [-SHELL_TOP_X, SHELL_TOP_MID], [-SHELL_TOP_X, SHELL_TOP_OUT],
    [-hx, SHELL_TOP_OUT]];

function shell_y0()     = CHASSIS_Y + CHASSIS_T;        // the wall's root, 5
function motor_post_h() = MOTOR_FACE_Y - shell_y0();    // 45
/** Top of the plunger rail and bottom of the board, the two things the
 *  shell's top and bottom edges are set by. */
function plu_top_z()    = CAR_Z + PLU_RINNER + PLU_RAIL_H;
function board_low_z()  = CAR_Z - BOARD_DOWN - 4.0;     // the USB socket

// --------------------------------------------------------- the board -------
//
// [D] Round the carousel, not above the motors. Three reasons, in order of
// weight:
//
//   * the USB socket then sits at the bottom on x = 0, so the cable the bot
//     is powered through leaves downwards and hangs there by itself - no
//     channel, no pigtail, no counterweight, and no roll bias (PLAN 7.9);
//   * about 35 g move from z +55 down to the magazine's own height, which
//     takes axesToCenterOfMass from 17,9 to 26,3 mm and the righting moment
//     up by 42 %;
//   * the bot loses the 60 mm of height the old board needed above the
//     motors and gains 24 at the bottom.
//
// [D] And it is a RECTANGLE with a round hole in it, not a C of varying
// width. Drawn as a C first, because the carousel is round and the chassis
// lobe it bolts to is round, and a ring looked like the honest answer. It is
// not, for three reasons:
//
//   * JLC bills the bounding box, not the copper. A C of ⌀144 is 18 100 mm2
//     of order area for 7 400 of board; this rectangle is 12 960 for 6 200.
//     Same parts, 28 % less billed.
//   * the corners are where a rectangle has material and a ring has none,
//     and they are the only places on this board big enough to take the XIAO
//     without eating the whole width;
//   * a C routes badly. Every net that has to get from one side to the other
//     goes the long way round, and the two ends of the C carry nothing.
//
// The ears the C had at the top are gone with it, and they cost nothing,
// because what they were avoiding was never above them: the plunger rail
// starts at r 50 and the motors stop at z -21, so a straight top edge at
// z = CAR_Z + 44 passes under both. That is the whole reason the outline may
// be straight all the way out to x = +-60 - and the reason it may be that
// wide at all is that the board's plane is 28 mm in front of the belts.
//
// [S] The XIAO is 21,14 x 17,78 x 4,42, measured from the vendor STEP in
// hardware/pcb/libs/3dmodels. It is the one part that sets a local width.
//
// What this supersedes: the two rectangular KiCad projects, 85 x 60 and
// 80 x 80. Neither is ordered. Re-laying the board out is PLAN 7.8.
BOARD_W        = 132.0;   // [D] out to the chassis's own width, which is
                          //   where CHASSIS_X_WING already is - so the board
                          //   still does not set the bot's silhouette, and
                          //   the last 12 mm of it are free in every sense
                          //   except the 1 296 mm2 of order area they cost.
BOARD_UP       =  44.0;   // [D] top edge above the magazine axis. Under the
                          //   motors (z -21) and under the plunger rail
                          //   (r 50), so the edge needs no notch for either.
BOARD_DOWN     =  64.0;   // [D] bottom edge below it. Set by what has to fit
                          //   between the hole and the edge on x = 0: the
                          //   USB-C receptacle, 17,5 mm of band.
BOARD_FILLET   =   5.0;   // the four corners; the lower two are the lowest,
                          //   outermost point of the whole bot
BOARD_HOLE_R   =  46.5;   // the carousel's hole, ⌀93; the front disc is
                          //   r 44,2 at this depth
BOARD_BOLT_A   = [60, 120, 180, 240, 300];   // clear of pads and roller posts
// [D] 49 and a ⌀8 boss, not 48 and ⌀9. At 48 the boss reached in to r 43,5
// and the magazine's front disc is r 44,2 at the same depth - they overlapped
// by 0,7 mm, which had been there since the standoffs were drawn and which
// only the solid intersection found. 49 with ⌀8 leaves 0,8.
BOARD_BOLT_R   =  49.0;   // on the chassis lobe's rim
BOARD_BOLT_D   =   2.6;   // M2.5
POST_CLEAR     =  12.0;   // the hole the chassis's roller posts come through
BOARD_BOSS_D   =   8.0;   // the standoffs the board sits on
BOARD_T        =   1.6;   // [S] JLC04161H-7628, four layers
BOARD_STANDOFF =   6.0;   // chassis back face to the board

function board_h()     = BOARD_UP + BOARD_DOWN;
function board_order() = BOARD_W * board_h();     // what JLC bills
function board_band()  = BOARD_DOWN - BOARD_HOLE_R;   // material on x = 0

// Half-width of the hole at a height z above the axis - and so how much of
// the top and bottom edges is edge and how much is hole.
function board_hole_half(z) = abs(z) >= BOARD_HOLE_R ? 0
    : sqrt(BOARD_HOLE_R * BOARD_HOLE_R - z * z);

// The circular cap the top edge cuts off the hole, at height d above the
// axis. acos is in degrees here, hence the conversion.
function board_cap(d) = d >= BOARD_HOLE_R ? 0
    : BOARD_HOLE_R * BOARD_HOLE_R * acos(d / BOARD_HOLE_R) * PI / 180
      - d * sqrt(BOARD_HOLE_R * BOARD_HOLE_R - d * d);

// Copper area: the rectangle, less the part of the hole that is inside it,
// less the three post holes. A shade pessimistic - the post hole at 165 deg
// overlaps the carousel's hole and is counted twice - and the fillets are
// ignored, which is 20 mm2 the other way. It is in the report because it is
// the number that says whether the parts fit at all.
function board_area() =
    board_order()
  - (PI * BOARD_HOLE_R * BOARD_HOLE_R - board_cap(BOARD_UP))
  - ROLLER_N * PI * POST_CLEAR * POST_CLEAR / 4;

function board_y()     = CHASSIS_Y + CHASSIS_T + BOARD_STANDOFF;
function board_bolts() = [for (a = BOARD_BOLT_A)
    [BOARD_BOLT_R * sin(a), CAR_Z + BOARD_BOLT_R * cos(a)]];

// [D] Where the three things that stand out go. The socket is the one that
// is not free: it has to be at the bottom on x = 0, facing down, or the
// whole point of putting the board down here is gone. The other two go in
// the bottom corners, which is the area the rectangle bought.
BOARD_USB_E   =   3.00;   // socket centre in from the bottom edge
BOARD_USB_L   =   9.00;   // [S] how far its footprint reaches in from it
// [S] the XIAO, from the vendor STEP: board, with the USB shell overhanging
XIAO          = [21.14, 17.78, 4.42];
SDCARD        = [14.00, 14.50, 1.90];   // [S] the push-push socket, J9
USB_CABLE_D   =   5.00;   // [S] a USB-C cable behind its moulded strain relief
BOARD_EDGE    =   4.00;   // keep-out from any outline, for the router

/** Centre of the XIAO: hard into the bottom right corner. */
function board_xiao_at() =
    [ BOARD_W / 2 - BOARD_EDGE - XIAO[0] / 2,
     -BOARD_DOWN + BOARD_EDGE + XIAO[1] / 2];

/** Centre of the card socket: on the left edge, where a card is reachable
 *  and where the hole has already curved away from the side. */
function board_sd_at() =
    [-BOARD_W / 2 + BOARD_EDGE + SDCARD[0] / 2, -20.0];

/** How much room the bottom corner leaves the XIAO: the distance from its
 *  inner corner to the carousel's hole. A ring had nothing here. */
function board_corner_free() =
    norm([BOARD_W / 2 - BOARD_EDGE - XIAO[0], BOARD_DOWN - BOARD_EDGE - XIAO[1]])
    - BOARD_HOLE_R;

/** The USB socket's mouth in the bot's frame (x, z): bottom edge, dead
 *  centre, facing down. */
function usb_xz() = [0, CAR_Z - BOARD_DOWN + BOARD_USB_E];

/** It leaves downwards. That is the whole point of the board being here. */
function usb_dir() = -1;

// The cable hangs straight down from the socket, so all it needs is for the
// socket to be clear below everything the carousel sweeps - which it is, by
// the width of the bottom band. This was the open check of PLAN 7.9.
function usb_cable_free() = (CAR_Z - collar_sweep()) - usb_xz()[1];

// --------------------------------------------------------------- servos -----

// ---------------------------------------------------------- the collar -----
//
// [D] One per pen, clamped on it with a grub screw, living behind the rear
// disc for good. It sets how far the tip stands out, which is how a 90 and a
// 130 mm pen end up level, it carries the return spring's seat, and it is
// what the plunger pushes. A pen is changed by pulling it out backwards with
// its collar on it; nothing is loosened and no length is re-set.
//
// 24, not 18: the return spring's seat is an annulus of De 20,4 round the pen,
// so the face has to reach r 12 to carry it with a lip. The sweep that costs
// is r 48,5, which the motors clear by 11,7 mm and the plunger rail by 2.
COLLAR_OD      = 24.0;
COLLAR_ID      = 10.0;    // clamps the pen; split, with an M3 grub screw
COLLAR_W       =  7.0;
// [D] The grub screw sits INSIDE the disc, on a radius of its own, and there
// is no boss. The boss used to stand 15,5 mm off the pen's axis tangentially,
// which is exactly where the bayonet's posts have to be - and 7 mm of wall
// round a ⌀10 bore taps M3 perfectly well without one. It also takes the
// collar's swept ring from r 44,3 to its own ⌀24.
COLLAR_SCREW_R =  8.0;    // the screw's axis, from the pen's axis
GRUB_D         =  3.0;    // M3, tapped in plastic, so nominal
// [D] 60, not 50,5: the return spring needs 11,5 mm of gap at the drawing
// position to stay off its own block length, and the collar has to clear the
// roller brackets, which now mount in front of the rim.
COLLAR_Y       = 60.0;

// --------------------------------------------------------- the plunger -----
//
// [D] What presses the working pen on the wall. It moves along y and nothing
// else, and that is the whole reason it works where a lever did not.
//
// The ring the pen shafts sweep, r = 31 to 42, is forbidden to anything fixed
// at every angle AND every depth, because a 130 mm tail is in it all the way
// back. A lever reaching in to the pen must therefore swing out of that ring
// before the magazine may index, which is what made it swing about z and put
// its servo either into the right motor or into the core. An axial plunger
// never enters the ring at all: it touches the collar's rear face in the band
// r 43 to 47,5, which is outside the shafts and still on the collar, and it
// gets out of the way by pulling straight back behind the collars.
//
// Force comes from a spring, not from the servo (PLAN.md 7.4):
//   zeichnen  - the spring pulls the carrier forward, the pen stops on the
//               wall, the servo pin idles in the slot's lost motion. The pen
//               force is the spring's, so it does not depend on the standoff
//               and the servo holds nothing for the whole job.
//   frei      - the servo pulls the carrier back past the retracted collars,
//               and the magazine may index. Peak servo load is the spring at
//               full stretch, 6,6 N on a 6,5 mm crank = 43 N*mm, a quarter of
//               an MG90S.
// Index friction is zero: when the carrier is back, nothing fixed touches any
// collar. That is the number that killed the cam ring - four collars sliding
// on a fixed land cost 223 to 574 N*mm at the crank against the FS90R's 147.
PLU_ANGLE      =  0.0;    // station 0's angle, straight up from the magazine

// [D] The guide radius is set by a moment, not by packaging. The pad can only
// touch the collar between r 43 and 47,5, so its resultant is 8,75 mm off the
// pen's axis and the same distance off the carrier's own guide. Every mm of
// that offset turns into side load on the guide and into friction that comes
// straight off the pen force, which is the one force that has to be known.
// At PLU_R 56 the offset was 10,75 mm and the guide ate 15 % of the spring;
// pulled in to 54 it eats 11 %, and 54 is as close as it goes: the rail's
// inner face then clears the collars' swept ring by 1,5 mm, with 1 mm of
// wall left under the rod. 53 would give 0,5 mm of clearance, which is not a
// clearance for two printed parts that pass each other four times a turn.
// The carrier is 32 mm long for the same reason: the shorter it is, the
// harder that moment presses on the rod.
PLU_R          = 54.0;    // the guide rod's axis, radius from magazine axis
PLU_RINNER     = 50.0;    // the rail's innermost face; collar sweep is 48,5
// 20, not 16: the spring runs above the rod at zug_z() = 8,25 and is De 6,
// so the outer web's underside has to stand clear of r 65,25.
PLU_RAIL_H     = 20.0;    // radial, r 50 to 70
PLU_RAIL_W     = 24.0;    // tangential; the channel inside it is 18 wide
PLU_ROD_D      =  6.0;    // steel rod, the carrier's only sliding pair
PLU_WALL       =  3.0;    // the rail's walls and web
PLU_FOOT_T     =  4.0;    // the foot's thickness, along the rail
PLU_CARRIER_L  = 34.0;    // [D] 34, not 32: the slot grew with the float and
                          //   needs the length behind it. Longer is better
                          //   for the couple anyway - see PLU_R below.
// [D] The rail's foot stands on two bosses rather than flat on the plate: a
// 3 mm plate is too thin to take an M3 heat-set insert, and a bolt head on
// the front face would rub on the wall the bot slides along.
PLU_FOOT_LIFT  =  4.0;
PLU_FOOT_PITCH = 16.0;
PLU_RAIL_Y0    = CHASSIS_Y + CHASSIS_T + PLU_FOOT_LIFT;
// [D] 114, not 118. The rail only has to reach past the carrier's rearmost
// position, and it had 7 mm of margin where 2 is asked for. Four millimetres
// of the bot's depth for nothing - PLAN.md 7.14 has where the rest of it is.
PLU_RAIL_Y1    = 114.0;
// The pad is a flat plate hanging from the carrier through the channel's open
// inner side, so it is as wide as the carrier and no wider - an annular
// sector of the same radial span would be 24,8 mm across at its outer edge
// and could not pass between the rail's walls. Only the part inside
// collar_sweep() ever touches anything.
PLU_PAD_R0     = 43.0;
PLU_PAD_R1     = PLU_RINNER;
PLU_PAD_T      =  3.0;
PLU_CAR_HALF   =  8.6;    // the carrier fills the channel: that is what
                          //   stops it turning on its rod
// [D] 5, not 2. The float is not slack, it is the TOLERANCE BAND: the band of
// standoff over which the spring still pulls and therefore still sets the pen
// force. Paper that is not flat against the wall, a plastered wall, a pen
// re-clamped by hand and a tip that wears are millimetres between them, and
// the bot is 0,006 N/mm stiff against its own wall (PLAN.md 7.12) - so
// outside this band there is no force at all: the pen either misses the paper
// or lifts the bot off its pads. 2 mm was also a constant that nothing in the
// model used; three checks below now have to honour it, and that is what made
// the rest of this block move.
// The band is two-sided, and it has to be: a pen only ever gets SHORTER as
// it wears, which the pad follows forward, but a collar clamped a millimetre
// long needs the pad to rest BEHIND nominal, and a wall that is not flat
// needs both. One-sided, the servo becomes a rigid forward stop on the other
// side - the exact failure PLAN.md 7.12 is about.
PLU_FLOAT      =  5.0;    // [D] forward of nominal: wear, a short clamp, a dip
PLU_FLOAT_BACK =  2.0;    // [D] behind it: a long clamp, a bump
PLU_CLEAR      =  3.0;    // [D] gap behind a retracted collar when pulled back
// [D] The crank is what sets the FORWARD float, and the slot has nothing to
// do with it: at the drawing end the pin stands 2*PLU_CRANK - plu_stroke()
// clear of the slot's rear wall, whatever the slot's length, because both
// ends of the pin's travel are fixed by the servo. The slot's length then has
// to hold that plus the backward float. Found 2026-11-23: with the crank at
// 8,5 the forward float came out 7 while the slot held 6, so the pin fouled
// the slot's front wall by 1 mm and the servo would have pushed the carrier
// forward - which is the one thing it must never do.
PLU_CRANK      =  8.0;    // servo crank; the pin's travel is twice this
PLU_SLOT_LOST  =  8.5;    // play in the slot: forward float plus backward
// [D] 97, not 92: the MG90S hangs off the rail's side with its body reaching
// 21,25 mm forward of its own axis, and at 92 that corner stood 1,4 mm inside
// the right motor's rear face at y = 72,15. 97 clears it by 3,6.
PLU_SERVO_Y    = 97.0;    // MG90S on the rail's side, output axis along x
PLU_PIN_D      =  3.0;    // the crank pin that runs in the carrier's slot

// The pad's two end positions, and the stroke that follows from them.
function plu_y_draw()  = COLLAR_Y + COLLAR_W;              // 67,0
function plu_y_free()  = COLLAR_Y + PEN_LIFT + COLLAR_W + PLU_CLEAR;  // 77,0
function plu_stroke()  = plu_y_free() - plu_y_draw();      // 10,0
// Where the carrier's body and its spring lug sit, in either state.
function plu_car_y(free = false) = plu_y_draw() + (free ? plu_stroke() : 0);
function plu_lug_y(free = false) = plu_car_y(free);
// The float the mechanism actually has, which is not the same as the float
// it is asked for. Forward comes from the crank alone; backward is what is
// left of the slot once the forward float is in it.
function plu_float_fwd()  = 2 * PLU_CRANK - plu_stroke();
function plu_float_back() = PLU_SLOT_LOST - plu_float_fwd();
function plu_slot_len()   = PLU_SLOT_LOST + PLU_PIN_D;

// Where the slot sits in the carrier. Its REAR wall is what the pin pushes
// against when retracting, so it is placed from the free state - and from the
// pin's rear FACE, not its centre. It used to be placed from the centre,
// which put half the pin through the wall at full retraction and hid the
// clash at the other end of the travel.
function plu_slot_x0() =
    PLU_SERVO_Y + PLU_CRANK + PLU_PIN_D / 2 - plu_y_free() - plu_slot_len();

// [D] Tension, not compression, and hooked forward along the rail instead of
// standing behind the carrier. A compression spring soft enough to hold 4,9 N
// with only 2,5 N of rise over the stroke needs ~48 mm of free length BEHIND
// the carrier's rearmost position, which would put structure at y = 160.
// Hooked forward it lies in the span the carrier travels through and costs no
// depth at all. Extension is 17,5 mm drawing and 27,5 free, 55 % of L0.
// [D] One tension spring, pulling FORWARD along the rail, ABOVE the rod.
// Three things fall out of that:
//   - A spring soft enough to hold 4,7 N with only 4,2 N of rise over the
//     stroke needs 4,7/R = 22 mm of deflection whatever its form. Standing
//     behind the carrier that is 22 mm of depth plus its block length, which
//     would put structure at y = 150 - the number this bot exists to avoid.
//     Lying along the rail it costs nothing: the carrier travels that span.
//   - Above the rod by exactly the amount the pad hangs below it, so the two
//     couples cancel. That is the whole reason it is ONE spring on the centre
//     plane and not two beside it: beside the rod they would have to live
//     outside the side walls, and the walls are what stop the carrier
//     turning. Above it, the guide carries almost no side load at all.
//   - Tension, so no hook has to clear the rod.
ZUG_DE         =  6.0;
ZUG_L0         = 41.0;
ZUG_RATE       =  0.370;  // N/mm; set so the pen lands on 2 N
ZUG_F0         =  0.50;   // initial tension
// [D] The anchor sits as far forward as the foot allows and the carrier's
// hook at its FRONT face, so the spring never passes through the carrier and
// the span is as long as it can be. A long span is what lets the rate be
// low, and a low rate is what keeps the pen force from moving when the bot
// stands a millimetre further off the wall.
ZUG_ANCHOR_Y   = 16.0;
// [D] The radial offset that cancels the pad's. Set equal to it below, so
// changing one moves the other and the cancellation cannot rot.
function zug_z() = PLU_R - pad_centroid_r();
function zug_ext(free = false) = plu_lug_y(free) - ZUG_ANCHOR_Y - ZUG_L0;
function zug_force(free = false) = ZUG_F0 + ZUG_RATE * zug_ext(free);

// ---------------------------------------------------- the force chain -----
//
// What the springs give and what is left on the paper. Friction is the whole
// difference, and both lots of it come from the same thing: the pad can only
// reach the collar outside r 43, so it pushes 8,17 mm off the carrier's rod
// and 9,33 mm off the pen's own axis. Each offset turns into a couple, the
// couple into side load, the side load into friction.
//
// Two sliding pairs, two coefficients, because they are not the same pair.
// MU_ROD is the carrier on its ground steel rod: 0,30 is the middle of what
// the literature gives for ABS on steel (0,25 to 0,35), and on ABS it would
// be 0,35 to 0,45, which is why that rod is steel and not a printed way.
// MU_PEN is the pen in its guide, which is POM or PTFE rings in a printed
// bore rather than a bare pen barrel - 0,15 to 0,25, taken at 0,20. Both are
// estimates to be checked with a scale, not specifications.
MU_ROD         = 0.30;
MU_PEN         = 0.20;
function pad_centroid_r() = (PLU_PAD_R0 + min(PLU_PAD_R1, collar_sweep())) / 2;
// Carrier on its rod. The spring's pull and the pad's push are meant to
// cancel about the rod, so what is left is however far the two lines of
// action really are from where they are drawn. PLU_ALIGN_ERR is that: a
// guess, and the honest reason this number is not zero.
PLU_ALIGN_ERR  =  1.5;
function carrier_loss() = 2 * MU_ROD * PLU_ALIGN_ERR / PLU_CARRIER_L;
// the pen in its two guides, front disc's face to the rear spigot's end
function pen_span()     = (PLATE_REAR_Y + PLATE_T + RET_GUIDE) - PLATE_FRONT_Y;
function pen_loss()     = 2 * MU_PEN * (pad_centroid_r() - CAR_R) / pen_span();
function ret_force()    = RET_RATE * (RET_L0 - ret_gap_draw());
function pad_force()    = zug_force(false) / (1 + carrier_loss());
function pen_force()    = pad_force() * (1 - pen_loss()) - ret_force();

// ------------------------------------------- what holds the bot on at all ---
//
// [S] The bot hangs on a vertical wall, so gravity presses it against nothing.
// The ONLY thing holding it there is that the belts run from the pulleys at
// y = BELT_Y out to anchors on the wall at y = 0, so each tension has an
// inward component T * BELT_Y / L. Carry the weight on two belts and that
// comes out, to within a percent over the whole area, as
//
//     F_wand  =  BELT_Y * m * g / (drop below the anchor line)
//
// which is 0,27 N at the bottom of a one-metre area and 0,09 N at three
// metres. Everything that touches the wall - three pads AND the pen - shares
// that one force, so the pen's own share can never exceed it. Found on
// 2026-11-23 by being asked why the pen needs 2 N; see PLAN.md 7.12.
BOT_MASS       = 0.573;   // [S] kg, PLAN.md 7.7
WORK_DROP      = [300, 900];  // [D] the drop range a 1 m area is drawn over
function wall_hold(drop) = BELT_Y * BOT_MASS * 9.81 / drop;

// [D] The target. pen_force() above is what the drawing actually gives; the
// two are compared in the report, and if they drift apart it is ZUG_RATE
// that moves, not this.
// OFFEN: 2,0 N was picked as a plausible pen force before anyone asked what
// the bot could push with. It cannot push with anything like it - see
// wall_hold() above - and the force chain that delivers it has to be redrawn.
// The number is left here, wrong, so the report keeps printing the gap.
PEN_FORCE      =  2.0;    // [D] target on the paper: spring minus return spring

FS90R          = [23.2, 12.5, 29.0];  // L x W x H, output axis along H
FS90R_SHAFT_X  = 5.7;                 // from the body's centre to the output axis
FS90R_TABS     = 32.25;               // [S] over the mounting tabs
MG90S          = [22.8, 12.2, 28.5];
MG90S_SHAFT_X  = 5.5;
MG90S_TABS     = 32.50;               // [S]; the tabs are what a check must use

CRANK_RPM      = 35;      // [D] the wheel's peak acceleration goes with omega^2

// --------------------------------------------------------------- checks -----

STRICT         = true;    // assert instead of only reporting
CHECK_STEP     = 2;       // degrees between samples of the magazine's rotation
MARGIN         = 1.0;     // [D] every clearance below is wanted on top of this

// Signed distance from a point to an axis-aligned box in the x/z plane:
// negative inside, positive outside.
function box_sd(p, c, h) =
    let(dx = abs(p[0] - c[0]) - h[0], dz = abs(p[1] - c[1]) - h[1])
    (dx > 0 || dz > 0) ? norm([max(dx, 0), max(dz, 0)]) : max(dx, dz);

MOTOR_C = [[-AXIS_DX / 2, 0], [AXIS_DX / 2, 0]];
MOTOR_H = [MOTOR_BODY / 2, MOTOR_BODY / 2];
PEN_OR  = PEN_D / 2 + PEN_CL;         // outer radius of a pen shaft with slack

// The pens pass through the motors' depth, so the whole swept circle counts,
// not just the four stations.
function sweep_vs_motors(radius = PEN_OR) =
    min([for (a = [0 : CHECK_STEP : 360 - CHECK_STEP])
            let(p = [CAR_R * sin(a), CAR_Z + CAR_R * cos(a)])
            min(box_sd(p, MOTOR_C[0], MOTOR_H), box_sd(p, MOTOR_C[1], MOTOR_H))
        ]) - radius;

function crank_reach()  = GEN_A + GEN_CRANK + GEN_PIN_D / 2 + GEN_RIM;
// The servo lies along +x with its output on the crank, so its far bottom
// corner is the point of the whole core group that reaches out furthest.
function servo_reach()  = norm([FS90R_SHAFT_X + FS90R[0] / 2,
                                GEN_A + FS90R[1] / 2]);
// How much room the core has before the pen shafts start.
function core_free()    = CAR_R - PEN_OR;
function collar_sweep() = CAR_R + COLLAR_OD / 2;
// The return spring's working lengths, from the rear disc to the collar.
function ret_gap_draw() = COLLAR_Y - (PLATE_REAR_Y + PLATE_T);
function ret_gap_free() = ret_gap_draw() + PEN_LIFT;
// How far back the return spring actually pushes a pen if nothing stops it:
// it runs out of push at its own free length, not at PEN_LIFT. Today those
// are 9,5 and 7,0 mm, and the 2,5 between them is an undesigned part.
function ret_free_lift() = RET_L0 - ret_gap_draw();
// How close to the wheel's axis the pin gets: it is nearest on the line of
// centres, so a - r. a - R is the same number only at n = 4 (the third hidden
// four), and it was the one row that failed when PEN_COUNT was turned up.
function slot_bottom()  = GEN_A - GEN_CRANK;
// With the Geneva wheel part of the magazine there is no stub through its
// bore any more; the only thing inside the slot bottoms is the mast's own
// clearance bore, which is why this check went from 1,06 mm to 1,56.
function hub_outer()    = MAST_FREE / 2;
// The support cone under the integral Geneva wheel: it starts where the hub
// ends at the rear disc and opens out to the wheel's own radius at the
// wheel's front face. As an angle from the vertical, printed standing, that
// is the overhang the printer has to hold.
function cone_y0()      = PLATE_REAR_Y + PLATE_T;
// The hub's length, front disc to the back of the rear one. The magazine is
// built from it and the rear bushing sits at its far end, so it lives here.
function cage_len()     = (PLATE_REAR_Y + PLATE_T) - PLATE_FRONT_Y;
function cone_angle()   = atan((GEN_R - HUB_OD / 2) / (GEN_Y - cone_y0()));

// ------------------------------------------- the mast's lead channel ------
//
// Distance from a point to a line SEGMENT, not to its line: the channel ends
// at mast_lead_r1() and three of the obstacles sit further out than that, so
// the infinite line would report a clash that is behind the channel's end.
function seg_dist(q, a, b) =
    let (ab = b - a, t = max(0, min(1, ((q - a) * ab) / (ab * ab))))
    norm(q - (a + t * ab));

/** Everything that stands on, or passes through, the plate's back face
 *  inside the lobe, as [centre, diameter]. The channel is a strip of
 *  MAST_LEAD_W between the magazine axis and mast_lead_r1(); this is the
 *  worst gap between its edge and any of them. */
function plate_face_bosses() = concat(
    [[[0, -PEN_DROP], PEN_HOLE_D]],
    [for (sx = [-1, 1]) [[sx * PLU_FOOT_PITCH / 2, CAR_Z + PLU_R], BOLT_BOSS_D]],
    [for (i = [0 : ROLLER_N - 1]) [roller_foot_xz(i), ROLLER_POST_D]],
    [for (q = PAD_AT) [q, PAD_D]],
    [for (h = board_bolts()) [h, BOARD_BOSS_D]],
    [for (b = motor_bolts()) [b, BOLT_BOSS_D]]);

function mast_lead_clear() =
    let (a = mast_lead_xz(0), b = mast_lead_xz(mast_lead_r1()))
    min([for (o = plate_face_bosses())
            seg_dist(o[0], a, b) - (MAST_LEAD_W + o[1]) / 2]);

/** What the notch's fit costs where it is paid: the crank's axis is GEN_A
 *  from the mast axis, so a rotation of the mast in its socket moves it
 *  tangentially by that much. The horn's flank is
 *  mast_ear_x() long with half the width difference to play in. */
function foot_backlash()  = atan((MAST_LEAD_W - MAST_NOTCH_W) / 2 / mast_ear_x());
function crank_wander()   = GEN_A * sin(foot_backlash());

CHECKS = [
    ["Stiftkreis frei an den Motoren vorbei", sweep_vs_motors(),              MARGIN],
    ["Kurbel bleibt im Kern",                 core_free() - crank_reach(),    MARGIN],
    ["Servo bleibt im Kern",                  core_free() - servo_reach(),    MARGIN],
    ["Magnet bleibt auf dem Arm",             (ARM_W - MAGNET_D) / 2,         1.5],
    ["Magnet frei von der Huelse",            (CAR_R - RET_SEAT_D / 2) - (MAGNET_R + MAGNET_D / 2), MARGIN],
    ["Schlitzgrund frei von der Nabe",        slot_bottom() - hub_outer(),    0.5],
    ["Teller im Gurtkorridor",                CORRIDOR_X - PLATE_R,           0.5],
    ["Rueckteller vor den Motoren",           MOTOR_FACE_Y - (PLATE_REAR_Y + PLATE_T), MARGIN],
    ["Tellerrand ausserhalb der Schaefte",    PLATE_R - (CAR_R + PEN_OR),     MARGIN],
    ["Laufrollen hinter der Riemenebene",     roller_bearing_y() - BELT_Y,    MARGIN],
    // What the disc carries may not stand through its own running track. The
    // sleeve bosses are flush with it by construction - PLATE_R is defined as
    // CAR_R + SLEEVE_OD/2 - and the spring's seat is bigger, so it is allowed
    // only behind the bearing.
    ["Laufbahn frei von den Huelsenbunden",   PLATE_R - (CAR_R + SLEEVE_OD / 2), 0],
    ["Laufbahn frei vom Federsitz",
        (PLATE_REAR_Y + PLATE_T - RET_SEAT_T) - (roller_bearing_y() + ROLLER_W), 0.25],
    ["Laufrollen im Gehaeuse",   (SHELL_X - SHELL_T) - (ROLLER_AT + ROLLER_R), MARGIN],
    ["Indexantrieb hinter dem Rueckteller",   (GEN_Y - GEN_W - GEN_GAP) - (PLATE_REAR_Y + PLATE_T), MARGIN],
    ["Buende frei an den Motoren vorbei",     sweep_vs_motors(COLLAR_OD / 2), MARGIN],
    ["Buende frei voneinander",      station_chord(CAR_R) - COLLAR_OD,        MARGIN],
    ["Federsitze frei voneinander",  station_chord(CAR_R) - RET_SEAT_D,       MARGIN],
    ["Arme getrennt an der Nabe",    station_chord(HUB_OD / 2) - ARM_W,       0.5],
    ["Buende hinter den Laufrollenboecken",   COLLAR_Y - ROLLER_Y1,           MARGIN],
    // the plunger: the whole mechanism in five clearances
    ["Stoesselpad ausserhalb der Schaftbahn", PLU_PAD_R0 - (CAR_R + PEN_OR),  MARGIN],
    ["Stoesselpad trifft den Bund",           min(PLU_PAD_R1, collar_sweep()) - PLU_PAD_R0, 3],
    ["Stoesselschiene ausserhalb der Bundbahn", PLU_RINNER - collar_sweep(),  1.5],
    ["Stoesselstange ausserhalb der Bundbahn", (PLU_R - PLU_ROD_D / 2) - collar_sweep(), 1.5],
    ["Stoesselschiene frei an den Motoren vorbei",
                                              (AXIS_DX / 2 - MOTOR_BODY / 2) - PLU_RAIL_W / 2, MARGIN],
    ["Vorwaertsfloat aus der Kurbel",         plu_float_fwd() - PLU_FLOAT,    0.5],
    ["Rueckwaertsfloat im Schlitz",     plu_float_back() - PLU_FLOAT_BACK,    0.5],
    ["Float passt vor die Blocklaenge",
        ret_gap_draw() - RET_SOLID - PLU_FLOAT,                                0.5],
    ["Kurbeltasche bleibt in der Schiene",
        (PLU_RINNER - PLU_R + PLU_RAIL_H) - (PLU_CRANK + 4),                   1.0],
    ["Schlitz liegt im Schlitten",
        PLU_CARRIER_L - (plu_slot_x0() + plu_slot_len()),                        3],
    // The tabs, not the body: they stand 4,85 mm proud of it at each end, and
    // it is a tab corner that comes closest to the motor.
    ["Stoesselservo frei vom rechten Motor",
        PLU_SERVO_Y - (MG90S_TABS / 2 + MG90S_SHAFT_X) - (MOTOR_FACE_Y + MOTOR_LEN), MARGIN],
    ["Schiene reicht hinter den Schlitten",   PLU_RAIL_Y1 - (plu_car_y(true) + PLU_CARRIER_L), 2],
    ["Zugfeder bleibt unter 60 % Dehnung",    0.6 * ZUG_L0 - zug_ext(true),   0],
    ["Zugfeder noch gespannt beim Zeichnen",  zug_ext(false),                 5],
    // The spring runs above the rod, under the web, in front of the carrier.
    // Both of these were found by rendering, not by reading the drawing.
    ["Zugfeder frei unter dem Steg",
        (PLU_RINNER - PLU_R + PLU_RAIL_H - PLU_WALL) - (zug_z() + ZUG_DE / 2), 0.75],
    ["Zugfederanker hinter dem Fuss",
        ZUG_ANCHOR_Y - (PLU_RAIL_Y0 + PLU_FOOT_T),                             0.5],
    // the return spring, which only works if it fits its own gap
    ["Rueckholfeder frei von der Blocklaenge", ret_gap_draw() - RET_SOLID,    1.0],
    ["Rueckholfeder bleibt vorgespannt",      RET_L0 - ret_gap_free(),        1.0],
    // The row above is only meaningful because something holds the pen at
    // PEN_LIFT: the bayonet's shoes. Without them the spring pushes a pen
    // 2,5 mm further, to its own free length, and then lets go of it - which
    // is what ret_free_lift() is for and why this row has to stay positive.
    // OFFEN. The pen cannot press harder than the belts press the whole bot
    // against the wall, and at the bottom of a one-metre area that is 0,27 N
    // against the 2,21 the plunger delivers. Push harder and the three pads
    // simply lift off and the bot rocks on the pen's tip. PLAN.md 7.12.
    ["Stiftkraft unter der Wandanpressung",
        wall_hold(WORK_DROP[1]) - pen_force(),                            0, true, "N"],
    ["Feder reicht bis an den Anschlag",      ret_free_lift() - PEN_LIFT,     1.0],
    ["Bajonettschuh traegt den Bund",         bay_overlap(),                  2.0],
    ["Bajonettpfosten frei vom Bund",         (BAY_T - BAY_W / 2) - COLLAR_OD / 2, 0.75],
    ["Bajonettpfosten frei von der Feder",    (BAY_T - BAY_W / 2) - RET_DE / 2,    1.0],
    ["Bajonett innerhalb der Padbahn",        PLU_PAD_R0 - bay_outer_r(),     1.0],
    ["Kerbe laesst die Bundwand stehen",      (BAY_HOOK - BAY_CL) - COLLAR_ID / 2, 2.0],
    // The notches cut two 5 mm gaps out of the spring's seat (56 deg of 360).
    // What has to be true is that the end coil bridges each one, so the gap
    // is measured against a quarter of its own circumference.
    ["Federende ueberbrueckt die Kerbe",      PI * RET_DE / 4 - BAY_NOTCH_W,  1.0],
    ["Bundschraube frei von den Kerben",      COLLAR_SCREW_R - BAY_NOTCH_W / 2 - GRUB_D / 2, 1.0],
    ["Federsitz auf dem Bund",                COLLAR_OD / 2 - RET_DE / 2,     1.0],
    ["Federsitz frei von der Stiftbohrung",   RET_DI / 2 - SLEEVE_BORE / 2,       1.0],
    ["Pulleynabe greift auf die Welle",       (BELT_Y - PULLEY_FRONT + PULLEY_HUB_L) - SHAFT_TIP_Y, 3],
    // the pulley and the plates share a depth, so this one is radial
    ["Pulley frei vom Teller",                norm([AXIS_DX / 2, -CAR_Z]) - PLATE_R - PULLEY_HUB_D / 2, MARGIN],
    ["Stift laenger als die Fuehrung",        PEN_LEN_SHORT - (PLATE_REAR_Y + PLATE_T), 10],
    // the guide rings: both have to stay in the bore at both ends of the stroke
    ["Vorderer Ring in der Bohrung",          RING_AT[0] - PLATE_FRONT_Y,     1],
    ["Hinterer Ring in der Bohrung",
        (PLATE_REAR_Y + PLATE_T + RET_GUIDE) - (RING_AT[1] + PEN_LIFT + RING_W), 1],
    ["Ringe weit genug auseinander",          RING_AT[1] - (RING_AT[0] + RING_W), 20],
    ["Ring gleitet in der Bohrung",          SLEEVE_BORE - RING_OD,          0.05],
    // The check that was missing when the ring was first drawn at ⌀10,3: it
    // had a 0,15 mm wall and its own chamfers ate all of it.
    ["Ringwand traegt",                       (RING_OD - PEN_D) / 2,          0.8],
    ["Huelsenwand traegt",                    (SLEEVE_OD - SLEEVE_BORE) / 2,  1.2],
    ["Rollenbockfuss frei von den Ringen",    roller_foot_inner() - ring_sweep(), 0.5],
    // the mast's two bushings
    ["Buchsensitz laesst Nabenwand stehen",   (HUB_OD - MAST_BUSH_OD) / 2,    1.5],
    ["Nabenwand um den Bundsitz",             (HUB_OD - MAST_BUSH_SEAT) / 2,  1.0],
    ["Mastwurzel vor dem Frontteller",
        PLATE_FRONT_Y - (CHASSIS_Y + CHASSIS_T + MAST_ROOT_H),                  0.4],
    ["Buchsen stuetzen weit auseinander",
        cage_len() - 2 * (MAST_BUSH_L + MAST_BUSH_FL_T),                        20],
    ["Nabe beruehrt den Mast nicht",          (MAST_FREE - MAST_OD) / 2,      0.4],
    // the integral Geneva wheel and what holds it up
    ["Stuetzkonus druckbar",                  45 - cone_angle(),              5],
    ["Stuetzkonus frei von den Federn",       (CAR_R - RET_DE / 2) - GEN_R,   2],
    // the chassis, in the 6 mm it has to live in
    ["Schale frei von der Platine",    SHELL_BAY_X - SHELL_T - BOARD_W / 2,    1.0],
    ["Schale frei von der Mechanik",   SHELL_X - SHELL_T - MECH_X,             1.0],
    ["Gurtfall frei von der Schale",   BELT_DROP_X - BELT_T / 2 - SHELL_X,     5.0],
    ["Schalendach ueber der Schiene",
        (SHELL_TOP_MID - SHELL_T) - plu_top_z(),                               2.0],
    ["Schalendach unter den Motoren",  -SHELL_TOP_OUT - MOTOR_BODY / 2,        2.0],
    ["Kastenwand frei von den Motoren",
        (AXIS_DX / 2 - MOTOR_BODY / 2) - SHELL_TOP_X,                          2.0],
    ["Kastenwand frei von der Schiene",
        (SHELL_TOP_X - SHELL_T) - PLU_RAIL_W / 2,                              2.0],
    ["Pulley hinter der Frontplatte",
        min(SHAFT_TIP_Y, BELT_Y - PULLEY_FRONT) - (CHASSIS_Y + CHASSIS_T),     5.0],
    ["Platinenbosse frei vom Frontteller",
        (BOARD_BOLT_R - BOARD_BOSS_D / 2) - PLATE_R,                           0.5],
    ["Servofenster umfasst den Servo",
        (servo_win_z()[1] - servo_win_z()[0]) - MG90S[2],                      2.0],
    ["Schalenboden unter der Platine", board_low_z() - (SHELL_BOT + SHELL_T),  1.0],
    ["Bay reicht hinter die Platine",
        (SHELL_BAY_Y - SHELL_BAY_RAMP) - (board_y() + XIAO[2] + BOARD_T),      2.0],
    ["Bay endet vor der Gurtebene",    (BELT_Y - BELT_W / 2) - SHELL_BAY_Y,    5.0],
    ["Deckel hinter dem Stoessel",     LID_Y - PLU_RAIL_Y1,                    2.0],
    ["Deckelloch laesst den Bund durch", LID_HOLE_D / 2 - collar_sweep(),      1.0],
    ["Deckelbosse traegt die Mutter",  LID_BOSS_L - INSERT_L,                  2.0],
    ["Deckellippe kuerzer als die Bosse", LID_BOSS_L - LID_LIP,                2.0],
    ["Deckellippe frei vom Servofenster",
        (LID_Y - LID_LIP) - servo_win_y()[1],                                  2.0],
    ["Bajonettnase unter der Schuhdicke", BAY_SHOE_T - BAY_NIB_H,              2.0],
    ["Motorsaeulen im Korridor",       motor_bolt_corridor(),                  1.0],
    ["Lagerbock vor dem Pulley",       (BELT_Y - PULLEY_FRONT) - bbr_pin_y0(),  1.0],
    ["Lagerpin reicht ans Lager",      BBR_PIN_L - (IDLER_W + 2),               4.0],
    // (The chute used to be asked to clear the wall. It crosses it now, on
    //  purpose and through a window - `Gurtfenster umfasst die Rutsche`.)
    ["Rutschenbolzen frei von den Motorsaeulen",
        min([for (b = BBR_BOLTS, m = motor_bolts()) if (m[0] > 0)
                norm([b[0] - m[0], b[1] - m[1]])]) - (BBR_BOSS_D + MOTOR_POST_D) / 2, 1.0],
    ["Rutschenbolzen auf dem Fluegel",
        min([for (b = BBR_BOLTS) min(CHASSIS_X_WING - b[0],
                                     MOTOR_BODY / 2 + 2 - abs(b[1]))]) - BBR_BOSS_D / 2, 1.0],
    ["Rutschenbolzen ausserhalb des Kastens",
        min([for (b = BBR_BOLTS) b[1]]) - BBR_BOSS_D / 2 - SHELL_TOP_OUT,      1.0],
    ["Rutschenbolzen frei vom Pulley",
        min([for (b = BBR_BOLTS) abs(b[1])]) - BBR_BOSS_D / 2 - PULLEY_HUB_D / 2, 1.0],
    // OFFEN. The chute's line passes 2,6 mm from the outer motor bolt's post
    // at (60,25 / -15,5), and it needs 7,2. The window it has to get through
    // is between that post's bottom at z -20 and the shell's top-outboard
    // edge at -24: four millimetres for five and a half. Steepening the
    // chute to duck under the post pushes it into the wall; flattening it
    // pushes it into the post. The way out is to drop SHELL_TOP_OUT from -24
    // to about -30 - the drum's own top is at -32,3, so the box still covers
    // everything - and then re-cut the chute at roughly 50 deg. Three
    // constants, and they move the enclosure's shoulder, so they are not a
    // change to make in passing. PLAN.md 7.15.
    ["Gurtfenster umfasst die Rutsche",
        (belt_win_z()[1] - belt_win_z()[0]) - (BBR_CH_T + BELT_T + 1.5) / sin(chute_angle()),
                                                                           4.0],
    ["Rutsche frei von der Motorsaeule",
        let (a = bbr_chute()[0], u = (bbr_chute()[1] - a) / norm(bbr_chute()[1] - a),
             v = [AXIS_DX / 2 + MOTOR_BOLT_PITCH / 2, -MOTOR_BOLT_PITCH / 2] - a)
        abs(v[0] * u[1] - v[1] * u[0])
        - MOTOR_POST_D / 2 - (BBR_CH_T + BELT_T + 1.5) / 2,                    1.0],
    ["Rutsche frei vom Andrucklager",
        norm(bbr_chute()[0] - idler_xz(1)) - IDLER_D / 2 - BBR_CH_WALL,        0.5],
    ["Chassis vor dem Fronttteller",          PLATE_FRONT_Y - (CHASSIS_Y + CHASSIS_T), 0.5],
    // the mast's foot: the socket, the notch that keeps it from turning, and
    // the lead's way out of the core. All three are one pocket - see the
    // block at MAST_LEAD_W.
    ["Wand vor dem Mastsitz",                 MAST_SEAT_WALL,                          0.8],
    ["Mastbohrung nimmt die Servoleitung",    MAST_ID - lead_bundle_d(),               0.2],
    ["Kanal nimmt drei Adern nebeneinander", MAST_LEAD_W - 3 * MAST_LEAD_D,            0.2],
    ["Kanaltiefe nimmt eine Ader",            mast_lead_t() - MAST_LEAD_D,             0.5],
    ["Kabelkanal endet hinter dem Tellerrand", mast_lead_r1() - PLATE_R,               0.5],
    ["Kabelkanal endet vor dem Platinenloch", BOARD_HOLE_R - mast_lead_r1(),           0.5],
    ["Kabelkanal frei von Pfosten und Pads",  mast_lead_clear(),                       1.5],
    // Half the pin's diameter is what the slot's mouth can swallow on entry.
    ["Kurbelversatz aus dem Fussspiel",       GEN_PIN_D / 2 - crank_wander(),            0],
    ["Mastsitz umfasst mehr als 180 Grad",    mast_seat_arc() - 180,      60, false, "deg"],
    // the other end of the same lead: it leaves the bore behind the clamp
    ["Mast steht hinter der Klemme vor",
        MAST_Y1 - (SERVO_PLATE_Y + CORE_CLAMP_L),                                      2],
    ["Chassis hinter der Wandebene",          CHASSIS_Y - PAD_H,                       0],
    ["Zurueckgezogene Spitze frei vom Chassis", PEN_LIFT - (CHASSIS_Y + CHASSIS_T),    1.5],
    ["Chassislobe umschliesst die Rollen",    CHASSIS_R_LOW - ROLLER_AT,               0.5],
    // A pad has to have plate behind it, and the rim is the only ring there is
    ["Unteres Pad innerhalb der Lobe",        CHASSIS_R_LOW - pad_r(0),                0],
    ["Unteres Pad auf dem Lobe-Rand",         pad_r(0) - (CHASSIS_R_LOW - CHASSIS_RIM), 0],
    ["Pads frei von den Rollenboecken",
        pad_to_post() - (ROLLER_FOOT_W + PAD_D) / 2,                                   1],
    // the belt idlers
    ["Andrucklager liegt am Gurt an",
        belt_back_r() + IDLER_D / 2 - IDLER_AT,                                        0],
    ["Andrucklager frei vom Pulleyzahn",
        IDLER_AT - IDLER_D / 2 - PULLEY_TOOTH_D / 2,                                   0.3],
    ["Andrucklager vor den Motoren",   MOTOR_FACE_Y - (BELT_Y + IDLER_W / 2),          1],
    // the slack run, once the chute has led it outboard
    ["Gurtfall frei vom Bundkreis",
        BELT_DROP_X - collar_sweep() - BELT_T / 2,                                     5],
    ["Gurtfall frei von den Rollenboecken",   belt_vs_rollers(),                       2],
    ["Gurtrutsche steil genug",               chute_angle() - 35,                      0],
    ["Motorbolzen ueber der Achse im Korridor", motor_bolt_corridor(),                 1],
    // the ring board. It is wider than the belt corridor and that is fine:
    // the corridor is a rule about the quadrant ABOVE the pulley axes, and
    // the belt is still 19 mm off the wall at the bot's own edge even with
    // the anchors as close as d = 600. The board sits at y 11.
    ["Platine frei vom Frontteller",          BOARD_HOLE_R - PLATE_R,                  2],
    // These three are why the outline may be a straight-sided rectangle at
    // all. The board's plane is 28 mm in front of the belts, its top edge is
    // below the motor bodies, and it is below the plunger rail's inner face -
    // so nothing above the magazine axis has to be cut around.
    ["Platine vor der Gurtebene",             BELT_Y - (board_y() + BOARD_T),         10],
    ["Platine unter den Motoren",             (-CAR_Z - BOARD_UP) - MOTOR_BODY / 2,    2],
    ["Platine unter der Stoesselschiene",     PLU_RINNER - BOARD_UP,                   2],
    ["Platine schmaler als das Chassis",      CHASSIS_X_WING - BOARD_W / 2,            0],
    ["Platinenloch auf dem Lobe-Rand",        BOARD_BOLT_R - (CHASSIS_R_LOW - CHASSIS_RIM), 2],
    ["Platinenloch unter der Platine",        BOARD_BOLT_R - BOARD_HOLE_R,             1],
    ["Unterkante traegt die USB-Buchse",      board_band() - BOARD_USB_L,              4],
    ["Ecke nimmt den XIAO auf",               board_corner_free(),                     4],
    ["Platinenstuetzen frei von Pfosten und Pads",
        2 * BOARD_BOLT_R * sin(15 / 2) - (BOARD_BOSS_D + PAD_D) / 2,                   2],
    ["Oberes Pad ueber den Motoren",          (32 - PAD_D / 2) - MOTOR_BODY / 2,       2],
    ["Oberes Pad auf der Platte",             CHASSIS_TOP - (32 + PAD_D / 2),          2],
    ["USB-Buchse unter dem Karussell",        usb_cable_free(),                        5],
];

// A row is [name, actual, required, open?, unit?]. `open` marks a clearance
// whose part has not been designed yet: it is reported and never asserted, so
// an unfinished corner of the model cannot quietly pass as solved, and cannot
// stop the rest of it rendering either. `unit` defaults to mm - a row that is
// not a length has to say so, or the report lies about what it printed.
function r2(x) = round(x * 100) / 100;
function unit_of(c) = is_undef(c[4]) ? "mm" : c[4];

module report() {
    echo(str("--- Scribbler Stiftwechsler, PEN_DROP = ", PEN_DROP,
             " mm, CAR_R = ", CAR_R, " mm ---"));
    echo(str("  Kraefte: Zugfedern ", r2(zug_force(false)), " N zeichnend / ",
             r2(zug_force(true)), " N frei, Servo ",
             r2(zug_force(true) * PLU_CRANK), " N*mm (",
             round(100 * zug_force(true) * PLU_CRANK / (1.8 * 98.0665)),
             " % MG90S)"));
    echo(str("  Kraefte: Pad ", r2(pad_force()), " N, Rueckholfeder ",
             r2(ret_force()), " N, auf dem Papier ", r2(pen_force()),
             " N (Ziel ", PEN_FORCE, ")"));
    echo(str("  Wand: die Gurte druecken den ganzen Bot mit ",
             r2(wall_hold(WORK_DROP[1])), " bis ", r2(wall_hold(WORK_DROP[0])),
             " N an (", WORK_DROP[1], " bis ", WORK_DROP[0],
             " mm unter der Ankerlinie) - das teilen sich drei Pads und der Stift"));
    echo(str("  Gurt: Umschlingung ", round(belt_wrap(BELT_ALPHA_MIN)), " bis ",
             round(belt_wrap(BELT_ALPHA_MAX)), " Grad, also ",
             r2(belt_wrap(BELT_ALPHA_MIN) / 360 * PULLEY_TEETH), " bis ",
             r2(belt_wrap(BELT_ALPHA_MAX) / 360 * PULLEY_TEETH),
             " von ", PULLEY_TEETH, " Zaehnen (ohne Lager ",
             r2(belt_wrap_bare(BELT_ALPHA_MAX) / 360 * PULLEY_TEETH), " bis ",
             r2(belt_wrap_bare(BELT_ALPHA_MIN) / 360 * PULLEY_TEETH), ")"));
    echo(str("  Mastfuss: Sitz ", r2(mast_seat_len()), " mm lang, ",
             round(mast_seat_arc()), " Grad Bohrung; Kerbe traegt ",
             r2(foot_stress(FS90R_STALL)), " MPa bei Servoanschlag, ",
             r2(foot_stress(2.1)), " beim Schalten - die runde Bohrung allein",
             " hatte nur ", r2(foot_friction()), " N*mm Reibung gegen 2,1 / ",
             FS90R_STALL, " N*mm. Verdrehspiel ", r2(foot_backlash()),
             " Grad = ", r2(crank_wander()), " mm an der Kurbel. Axial haelt",
             " Fuegeklebstoff: ", round(PI * MAST_OD * mast_seat_len()),
             " mm2 Fuge."));
    echo(str("  Platine: ", r2(BOARD_W), " x ", r2(board_h()), " mm Rechteck, Loch ",
             r2(2 * BOARD_HOLE_R), ", Band unten ", r2(board_band()), " mm; Kupfer ",
             round(board_area()), " mm2 (gebraucht ~4750), Bestellflaeche ",
             round(board_order()), " mm2"));
    for (c = CHECKS)
        echo(str(c[1] >= c[2] ? "  OK    " : (c[3] ? "  OFFEN " : "  FAIL  "),
                 c[0], ": ", r2(c[1]), " ", unit_of(c), " (gefordert ", c[2], ")"));
    if (STRICT)
        for (c = CHECKS)
            assert(c[3] || c[1] >= c[2],
                   str(c[0], ": nur ", r2(c[1]), " ", unit_of(c),
                       ", gefordert ", c[2], " ", unit_of(c)));
}

function failed() = [for (c = CHECKS) if (!c[3] && c[1] < c[2]) c[0]];
function open_points() = [for (c = CHECKS) if (c[3] && c[1] < c[2]) c[0]];
