// Bought parts in the assembly, not for printing.
// Imports the meshes in ../vitamins and puts them where they sit in the machine.
// The meshes keep the axes they were modelled in, so each row carries a placement:
// [file, colour, first three rows of the matrix that brings it into the frame of config.scad].
// All rows show the rest position: pen 1 active but raised, crank down, lever raised.
// assembly.scad moves the groups from there.
//
// What it is not: the parts list. Quantities to buy are in ../description.md.
include <config.scad>

VITAMINS_DIR = "../vitamins/";

module vitamins(rows) {
    for (r = rows) color(r[1]) multmatrix(concat(r[2], [[0, 0, 0, 1]]))
        import(str(VITAMINS_DIR, r[0], ".stl"), convexity = 6);
}

// moves with: nothing, fixed to the tray
place_tray = [
    ["axle_6x57_5", "#a9adb2", [[0, 1, 0, 0], [-1, 0, 0, -28], [0, 0, 1, 5.2]]],  // shaft
    ["screw_m4x12_countersunk", "#8d9196", [[1, 0, 0, 0], [0, -1, 0, -28], [0, 0, -1, 1.75]]],  // axle_screw_rear
    ["wave_washer_m6", "#b9bcc0", [[1, 0, 0, 0], [0, 1, 0, -28], [0, 0, 1, 20.85]]],  // wave_washer
    ["washer_m6", "#b9bcc0", [[1, 0, 0, 0], [0, 1, 0, -28], [0, 0, 1, 22.35]]],  // washer_rear
    ["washer_m6", "#b9bcc0", [[1, 0, 0, 0], [0, 1, 0, -28], [0, 0, 1, 51.2]]],  // washer_front
    ["setscrew_m3x6", "#8d9196", [[0, 0, 1, 2.6], [0, -1, 0, -28], [1, 0, 0, 57.3]]],  // cap_screw
    ["square_nut_m3", "#b9bcc0", [[0, 0, 1, 4.95], [0, -1, 0, -28], [1, 0, 0, 57.3]]],  // cap_nut
    ["control_board", "#1f6b4a", [[1, 0, 0, 0], [0, 0, 1, 0], [0, -1, 0, 0]]],  // board
    ["screw_m2x6_button", "#8d9196", [[1, 0, 0, -39], [0, 1, 0, -144.9], [0, 0, 1, 9.6]]],  // board_bolts[0]
    ["screw_m2x6_button", "#8d9196", [[1, 0, 0, 39], [0, 1, 0, -144.9], [0, 0, 1, 9.6]]],  // board_bolts[1]
    ["screw_m2x6_button", "#8d9196", [[1, 0, 0, -39], [0, 1, 0, -91.9], [0, 0, 1, 9.6]]],  // board_bolts[2]
    ["screw_m2x6_button", "#8d9196", [[1, 0, 0, 39], [0, 1, 0, -91.9], [0, 0, 1, 9.6]]],  // board_bolts[3]
    ["hall_sensor_drv5055", "#26272b", [[1, 0, 0, 0], [0, 1, 0, -42], [0, 0, 1, 14]]],  // hall_drum
    ["ptfe_glide_20x6", "#f7f7f5", [[1, 0, 0, -74], [0, -1, 0, 11], [0, 0, -1, 6]]],  // feet[0]
    ["ptfe_glide_20x6", "#f7f7f5", [[1, 0, 0, 74], [0, -1, 0, 11], [0, 0, -1, 6]]],  // feet[1]
    ["ptfe_glide_20x6", "#f7f7f5", [[1, 0, 0, -22], [0, -1, 0, -128], [0, 0, -1, 6]]],  // feet[2]
    ["ptfe_glide_20x6", "#f7f7f5", [[1, 0, 0, 22], [0, -1, 0, -128], [0, 0, -1, 6]]],  // feet[3]
    ["cable_hall_sensor", "#33363a", [[1, 0, 0, 0], [0, 0, 1, 0], [0, -1, 0, 0]]],  // hall_cable
];

// moves with: the deck, including tower and motors
place_deck = [
    ["stepper_17hs08_1004s", "#33363a", [[1, 0, 0, -64], [0, 1, 0, 0], [0, 0, 1, 28]]],  // motor_l
    ["stepper_17hs08_1004s", "#33363a", [[1, 0, 0, 64], [0, 1, 0, 0], [0, 0, 1, 28]]],  // motor_r
    ["gt2_pulley_16t_5mm", "#c4c7cb", [[1, 0, 0, -64], [0, 1, 0, 0], [0, 0, 1, 31.25]]],  // pulley_l
    ["gt2_pulley_16t_5mm", "#c4c7cb", [[1, 0, 0, 64], [0, 1, 0, 0], [0, 0, 1, 31.25]]],  // pulley_r
    ["bearing_623zz", "#c4c7cb", [[1, 0, 0, -60.3], [0, 1, 0, -10.3], [0, 0, 1, 34]]],  // roller_l
    ["bearing_623zz", "#c4c7cb", [[1, 0, 0, 60.3], [0, 1, 0, -10.3], [0, 0, 1, 34]]],  // roller_r
    ["screw_m3x16_countersunk", "#8d9196", [[1, 0, 0, -60.3], [0, -1, 0, -10.3], [0, 0, -1, 30.2]]],  // roller_screw_l
    ["screw_m3x16_countersunk", "#8d9196", [[1, 0, 0, 60.3], [0, -1, 0, -10.3], [0, 0, -1, 30.2]]],  // roller_screw_r
    ["heat_set_insert_m3x4", "#c9a24a", [[1, 0, 0, -60.3], [0, 1, 0, -10.3], [0, 0, 1, 38]]],  // roller_insert_l
    ["heat_set_insert_m3x4", "#c9a24a", [[1, 0, 0, 60.3], [0, 1, 0, -10.3], [0, 0, 1, 38]]],  // roller_insert_r
    ["servo_mg90s", "#2b5c9e", [[1, 0, 0, 0], [0, 1, 0, -80], [0, 0, 1, 0]]],  // drum_servo
    ["servo_mg90s", "#2b5c9e", [[0, 0, -1, 41.5], [0, -1, 0, 32], [-1, 0, 0, 75.5]]],  // lift_servo
    ["screw_m3x8_countersunk", "#8d9196", [[1, 0, 0, -34], [0, 1, 0, 18], [0, 0, 1, 32]]],  // deck_bolts[0]
    ["screw_m3x8_countersunk", "#8d9196", [[1, 0, 0, 34], [0, 1, 0, 18], [0, 0, 1, 32]]],  // deck_bolts[1]
    ["screw_m3x8_countersunk", "#8d9196", [[1, 0, 0, -80], [0, 1, 0, -31], [0, 0, 1, 32]]],  // deck_bolts[2]
    ["screw_m3x8_countersunk", "#8d9196", [[1, 0, 0, 80], [0, 1, 0, -31], [0, 0, 1, 32]]],  // deck_bolts[3]
    ["screw_m3x8_countersunk", "#8d9196", [[1, 0, 0, -62], [0, 1, 0, -78], [0, 0, 1, 32]]],  // deck_bolts[4]
    ["screw_m3x8_countersunk", "#8d9196", [[1, 0, 0, 62], [0, 1, 0, -78], [0, 0, 1, 32]]],  // deck_bolts[5]
    ["screw_m3x8_countersunk", "#8d9196", [[1, 0, 0, -49.2], [0, 1, 0, -133], [0, 0, 1, 32]]],  // deck_bolts[6]
    ["screw_m3x8_countersunk", "#8d9196", [[1, 0, 0, 49.2], [0, 1, 0, -133], [0, 0, 1, 32]]],  // deck_bolts[7]
    ["screw_m3x8_countersunk", "#8d9196", [[1, 0, 0, -79.5], [0, 1, 0, -15.5], [0, 0, 1, 32]]],  // motor_bolts_l[0]
    ["screw_m3x8_countersunk", "#8d9196", [[1, 0, 0, -48.5], [0, 1, 0, -15.5], [0, 0, 1, 32]]],  // motor_bolts_l[1]
    ["screw_m3x8_countersunk", "#8d9196", [[1, 0, 0, -79.5], [0, 1, 0, 15.5], [0, 0, 1, 32]]],  // motor_bolts_l[2]
    ["screw_m3x8_countersunk", "#8d9196", [[1, 0, 0, -48.5], [0, 1, 0, 15.5], [0, 0, 1, 32]]],  // motor_bolts_l[3]
    ["screw_m3x8_countersunk", "#8d9196", [[1, 0, 0, 48.5], [0, 1, 0, -15.5], [0, 0, 1, 32]]],  // motor_bolts_r[0]
    ["screw_m3x8_countersunk", "#8d9196", [[1, 0, 0, 79.5], [0, 1, 0, -15.5], [0, 0, 1, 32]]],  // motor_bolts_r[1]
    ["screw_m3x8_countersunk", "#8d9196", [[1, 0, 0, 48.5], [0, 1, 0, 15.5], [0, 0, 1, 32]]],  // motor_bolts_r[2]
    ["screw_m3x8_countersunk", "#8d9196", [[1, 0, 0, 79.5], [0, 1, 0, 15.5], [0, 0, 1, 32]]],  // motor_bolts_r[3]
    ["screw_m3x8_countersunk", "#8d9196", [[1, 0, 0, -16], [0, -1, 0, 23], [0, 0, -1, 28]]],  // tower_bolts[0]
    ["screw_m3x8_countersunk", "#8d9196", [[1, 0, 0, 18], [0, -1, 0, 23], [0, 0, -1, 28]]],  // tower_bolts[1]
    ["screw_m3x8_countersunk", "#8d9196", [[1, 0, 0, -16], [0, -1, 0, 36.5], [0, 0, -1, 28]]],  // tower_bolts[2]
    ["screw_m3x8_countersunk", "#8d9196", [[1, 0, 0, 18], [0, -1, 0, 36.5], [0, 0, -1, 28]]],  // tower_bolts[3]
    ["screw_m2x10_countersunk", "#8d9196", [[1, 0, 0, -8.5], [0, 1, 0, -80], [0, 0, 1, 32]]],  // servo_bolts[0]
    ["screw_m2x10_countersunk", "#8d9196", [[1, 0, 0, 19.3], [0, 1, 0, -80], [0, 0, 1, 32]]],  // servo_bolts[1]
    ["lock_nut_m2", "#8d9196", [[0, 1, 0, -8.5], [1, 0, 0, -80], [0, 0, -1, 25.5]]],  // servo_nuts[0]
    ["lock_nut_m2", "#8d9196", [[0, 1, 0, 19.3], [1, 0, 0, -80], [0, 0, -1, 25.5]]],  // servo_nuts[1]
    ["screw_m2x10_countersunk", "#8d9196", [[0, 0, -1, 9.5], [0, -1, 0, 32], [-1, 0, 0, 84]]],  // lift_bolts[0]
    ["screw_m2x10_countersunk", "#8d9196", [[0, 0, -1, 9.5], [0, -1, 0, 32], [-1, 0, 0, 56.2]]],  // lift_bolts[1]
    ["lock_nut_m2", "#8d9196", [[0, 0, 1, 16], [1, 0, 0, 32], [0, 1, 0, 84]]],  // lift_nuts[0]
    ["lock_nut_m2", "#8d9196", [[0, 0, 1, 16], [1, 0, 0, 32], [0, 1, 0, 56.2]]],  // lift_nuts[1]
    ["magnet_6x3", "#c4c7cb", [[1, 0, 0, -44.5], [0, 1, 0, 7], [0, 0, 1, 29]]],  // deck_magnets[0]
    ["magnet_6x3", "#c4c7cb", [[1, 0, 0, 44.5], [0, 1, 0, 7], [0, 0, 1, 29]]],  // deck_magnets[1]
    ["magnet_6x3", "#c4c7cb", [[1, 0, 0, -44.5], [0, 1, 0, -107], [0, 0, 1, 29]]],  // deck_magnets[2]
    ["magnet_6x3", "#c4c7cb", [[1, 0, 0, 44.5], [0, 1, 0, -107], [0, 0, 1, 29]]],  // deck_magnets[3]
    ["cable_display", "#33363a", [[1, 0, 0, 0], [0, 0, 1, 0], [0, -1, 0, 0]]],  // display_cable
    ["cable_motor_left", "#33363a", [[1, 0, 0, 0], [0, 0, 1, 0], [0, -1, 0, 0]]],  // motor_cable_l
    ["cable_motor_right", "#33363a", [[1, 0, 0, 0], [0, 0, 1, 0], [0, -1, 0, 0]]],  // motor_cable_r
    ["cable_lift_servo", "#33363a", [[1, 0, 0, 0], [0, 0, 1, 0], [0, -1, 0, 0]]],  // lift_cable
    ["cable_turret_servo", "#33363a", [[1, 0, 0, 0], [0, 0, 1, 0], [0, -1, 0, 0]]],  // turret_cable
    ["screw_m3x8_button", "#8d9196", [[0, 0, 1, -57.2], [0, 1, 0, -56], [-1, 0, 0, 37]]],  // stop_bolts_l[0]
    ["screw_m3x8_button", "#8d9196", [[0, 0, 1, -57.2], [0, 1, 0, -44], [-1, 0, 0, 37]]],  // stop_bolts_l[1]
    ["screw_m3x8_button", "#8d9196", [[0, 0, -1, 57.2], [0, -1, 0, -44], [-1, 0, 0, 37]]],  // stop_bolts_r[0]
    ["screw_m3x8_button", "#8d9196", [[0, 0, -1, 57.2], [0, -1, 0, -56], [-1, 0, 0, 37]]],  // stop_bolts_r[1]
    ["gt2_belt_end", "#2b2d31", [[1, 0, 0, -65.3], [0, 0, 1, -44.3], [0, -1, 0, 36]]],  // tail_l
    ["gt2_belt_end", "#2b2d31", [[-1, 0, 0, 65.3], [0, 0, -1, -44.3], [0, -1, 0, 36]]],  // tail_r
];

// moves with: the lift lever, shown raised
place_lever = [
    ["servo_horn_lift_cut", "#2a2a2c", [[0, 0, -1, 0.3], [-0.1908, -0.9816, 0, 32], [-0.9816, 0.1908, 0, 75.5]]],  // lift_horn
    ["screw_1_7x6_self_tapping", "#8d9196", [[0, 0, 1, 2.4], [-0.1908, 0.9816, 0, 30.7597], [-0.9816, -0.1908, 0, 69.1194]]],  // lift_horn_screw
    ["screw_1_7x6_self_tapping", "#8d9196", [[0, 0, 1, 2.4], [-0.1908, 0.9816, 0, 23.0672], [-0.9816, -0.1908, 0, 77.2364]]],  // lift_horn_screw_2
];

// moves with: the Geneva driver, shown at rest
place_driver = [
    ["servo_horn_turret_cut", "#f4f4f0", [[-1, 0, 0, 0], [0, -1, 0, -80], [0, 0, 1, 40.9]]],  // drum_horn
    ["screw_1_7x6_self_tapping", "#8d9196", [[-1, 0, 0, -7.5], [0, 1, 0, -80], [0, 0, -1, 38.9]]],  // drum_horn_screw_a
    ["screw_1_7x6_self_tapping", "#8d9196", [[-1, 0, 0, 7.5], [0, 1, 0, -80], [0, 0, -1, 38.9]]],  // drum_horn_screw_b
    ["dowel_pin_4x10", "#c4c7cb", [[-1, 0, 0, 0], [0, -1, 0, -106], [0, 0, 1, 55]]],  // crank_pin
];

// moves with: the drum, shown with pen 1 active
place_drum = [
    ["bushing_6x8x8_flanged", "#b98a4a", [[1, 0, 0, 0], [0, 1, 0, -28], [0, 0, 1, 25]]],  // bearing_rear
    ["bushing_6x8x8_flanged", "#b98a4a", [[1, 0, 0, 0], [0, -1, 0, -28], [0, 0, -1, 50]]],  // bearing_front
    ["spring_0_4x5_4x53", "#c4c7cb", [[1, 0, 0, 0], [0, 1, 0, -13.5], [0, 0, 1, 22.5]]],  // springs[0]
    ["spring_0_4x5_4x53", "#c4c7cb", [[0.5, 0.866, 0, 12.5574], [-0.866, 0.5, 0, -20.75], [0, 0, 1, 22.5]]],  // springs[1]
    ["spring_0_4x5_4x53", "#c4c7cb", [[-0.5, 0.866, 0, 12.5574], [-0.866, -0.5, 0, -35.25], [0, 0, 1, 22.5]]],  // springs[2]
    ["spring_0_4x5_4x53", "#c4c7cb", [[-1, 0, 0, 0], [0, -1, 0, -42.5], [0, 0, 1, 22.5]]],  // springs[3]
    ["spring_0_4x5_4x53", "#c4c7cb", [[-0.5, -0.866, 0, -12.5574], [0.866, -0.5, 0, -35.25], [0, 0, 1, 22.5]]],  // springs[4]
    ["spring_0_4x5_4x53", "#c4c7cb", [[0.5, -0.866, 0, -12.5574], [0.866, 0.5, 0, -20.75], [0, 0, 1, 22.5]]],  // springs[5]
    ["pen_11_5mm", "#d6293a", [[0.5, 0, 0.866, 24.2487], [-0.866, 0, 0.5, -14], [0, -1, 0, 0]]],  // pen_2
    ["pen_11_5mm", "#2563c9", [[-0.5, 0, 0.866, 24.2487], [-0.866, 0, -0.5, -42], [0, -1, 0, 0]]],  // pen_3
    ["pen_11_5mm", "#2c9a4b", [[-1, 0, 0, 0], [0, 0, -1, -56], [0, -1, 0, 0]]],  // pen_4
    ["pen_9_4mm", "#f2b91d", [[-0.5, 0, -0.866, -24.2487], [0.866, 0, -0.5, -42], [0, -1, 0, 0]]],  // pen_5
    ["pen_8mm", "#7a3fb0", [[0.5, 0, -0.866, -24.2487], [0.866, 0, 0.5, -14], [0, -1, 0, 0]]],  // pen_6
    ["magnet_6x3", "#c4c7cb", [[1, 0, 0, 0], [0, 1, 0, -42], [0, 0, 1, 18]]],  // magnet_drum
    ["magnet_6x3", "#c4c7cb", [[1, 0, 0, -12.1244], [0, 1, 0, -35], [0, 0, 1, 18]]],  // magnets[0]
    ["magnet_6x3", "#c4c7cb", [[0.5, 0.866, 0, -12.1244], [-0.866, 0.5, 0, -21], [0, 0, 1, 18]]],  // magnets[1]
    ["magnet_6x3", "#c4c7cb", [[-0.5, 0.866, 0, 0], [-0.866, -0.5, 0, -14], [0, 0, 1, 18]]],  // magnets[2]
    ["magnet_6x3", "#c4c7cb", [[-1, 0, 0, 12.1244], [0, -1, 0, -21], [0, 0, 1, 18]]],  // magnets[3]
    ["magnet_6x3", "#c4c7cb", [[-0.5, -0.866, 0, 12.1244], [0.866, -0.5, 0, -35], [0, 0, 1, 18]]],  // magnets[4]
];

// moves with: the sleeve of the active pen
place_pen = [
    ["pen_11_5mm", "#26272b", [[1, 0, 0, 0], [0, 0, 1, 0], [0, -1, 0, 0]]],  // pen_1
];

// moves with: the cover
place_cover = [
    ["hex_nut_m12", "#8d9196", [[1, 0, 0, -37], [0, 1, 0, -68], [0, 0, 1, 81]]],  // ballast_nuts[0]
    ["hex_nut_m12", "#8d9196", [[1, 0, 0, 37], [0, 1, 0, -68], [0, 0, 1, 81]]],  // ballast_nuts[1]
    ["hex_nut_m12", "#8d9196", [[1, 0, 0, -37], [0, 1, 0, -68], [0, 0, 1, 71]]],  // ballast_nuts[2]
    ["hex_nut_m12", "#8d9196", [[1, 0, 0, 37], [0, 1, 0, -68], [0, 0, 1, 71]]],  // ballast_nuts[3]
    ["display_sh1107_1_5in", "#2a2c2f", [[1, 0, 0, 0], [0, 1, 0, -88.6], [0, 0, 1, 90.9]]],  // display
    ["screw_m2x6_button", "#8d9196", [[-1, 0, 0, -13], [0, 1, 0, -108.95], [0, 0, -1, 84.6]]],  // clamp_bolts[0]
    ["screw_m2x6_button", "#8d9196", [[-1, 0, 0, -13], [0, 1, 0, -68.25], [0, 0, -1, 84.6]]],  // clamp_bolts[1]
    ["screw_m2x6_button", "#8d9196", [[-1, 0, 0, 13], [0, 1, 0, -108.95], [0, 0, -1, 84.6]]],  // clamp_bolts[2]
    ["screw_m2x6_button", "#8d9196", [[-1, 0, 0, 13], [0, 1, 0, -68.25], [0, 0, -1, 84.6]]],  // clamp_bolts[3]
    ["magnet_6x3", "#c4c7cb", [[1, 0, 0, -44.5], [0, 1, 0, 7], [0, 0, 1, 32]]],  // cover_magnets[0]
    ["magnet_6x3", "#c4c7cb", [[1, 0, 0, 44.5], [0, 1, 0, 7], [0, 0, 1, 32]]],  // cover_magnets[1]
    ["magnet_6x3", "#c4c7cb", [[1, 0, 0, -44.5], [0, 1, 0, -107], [0, 0, 1, 32]]],  // cover_magnets[2]
    ["magnet_6x3", "#c4c7cb", [[1, 0, 0, 44.5], [0, 1, 0, -107], [0, 0, 1, 32]]],  // cover_magnets[3]
];

module tray_vitamins()   { vitamins(place_tray); }
module deck_vitamins()   { vitamins(place_deck); }
module lever_vitamins()  { vitamins(place_lever); }
module driver_vitamins() { vitamins(place_driver); }
module drum_vitamins()   { vitamins(place_drum); }
module pen_vitamins()    { vitamins(place_pen); }
module cover_vitamins()  { vitamins(place_cover); }

// Opened on its own, the file shows all bought parts
tray_vitamins(); deck_vitamins(); lever_vitamins(); driver_vitamins();
drum_vitamins(); pen_vitamins(); cover_vitamins();
