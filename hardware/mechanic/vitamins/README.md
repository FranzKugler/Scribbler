# Vitamins: bought parts

Every part comes as `.stl` (used by `../scad/vitamins.scad`) and `.step` (for CAD programs), in mm.

These are envelopes for fit and clearance, not likenesses: no thread flanks, no markings. They were
modelled for the 3D build from data sheets and from Franz's measurements of the real parts, and their
sizes are the ones the printed parts were designed around. The parts list with everything to buy is in
[../description.md](../description.md).

| File | In the assembly | Part |
|---|---|---|
| `stepper_17hs08_1004s` | 2 | Stepper motor NEMA 17, 17HS08-1004S, 42 x 20 mm |
| `gt2_pulley_16t_5mm` | 2 | GT2 pulley, 16 teeth, 5 mm bore, teeth not drawn |
| `bearing_623zz` | 2 | Ball bearing 623ZZ |
| `servo_mg90s` | 2 | Micro servo MG90S, turret (360 degrees) and lift (180 degrees) |
| `servo_horn_turret_cut` | 1 | Cross horn of the turret servo, cut and drilled |
| `servo_horn_lift_cut` | 1 | Cross horn of the lift servo, cut and drilled |
| `control_board` | 1 | Scribbler board with its tallest components, envelope of `../../pcb` |
| `display_sh1107_1_5in` | 1 | Display 1.5 inch SH1107 |
| `hall_sensor_drv5055` | 1 | Hall sensor DRV5055A4, TO-92 |
| `magnet_6x3` | 14 | Neodymium magnet |
| `axle_6x57_5` | 1 | Axle, cut from the 140 mm shaft, with its flat |
| `bushing_6x8x8_flanged` | 2 | Flanged bronze bushing |
| `washer_m6` | 2 | Washer M6 |
| `wave_washer_m6` | 1 | Wave washer M6, drawn flat in its installed height |
| `dowel_pin_4x10` | 1 | Dowel pin of the Geneva driver |
| `spring_0_4x5_4x53` | 6 | Return spring, drawn at its installed length |
| `ptfe_glide_20x6` | 4 | PTFE glide |
| `heat_set_insert_m3x4` | 2 | Heat-set insert M3 x 4. Only the two in the roller caps are placed, 14 are needed |
| `square_nut_m3` | 1 | Square nut DIN 562 |
| `hex_nut_m12` | 4 | Hex nut M12, 19 mm across flats |
| `lock_nut_m2` | 4 | Lock nut DIN 985 |
| `screw_m3x8_countersunk` | 20 | ISO 10642 |
| `screw_m3x16_countersunk` | 2 | ISO 10642 |
| `screw_m4x12_countersunk` | 1 | ISO 10642 |
| `screw_m2x10_countersunk` | 4 | ISO 7046 or ISO 14581 |
| `screw_m3x8_button` | 4 | ISO 7380-1 |
| `screw_m2x6_button` | 8 | Button head |
| `screw_1_7x6_self_tapping` | 4 | Pan head, for plastic |
| `setscrew_m3x6` | 1 | ISO 4029 |
| `gt2_belt_end` | 2 | Free belt end, a straight piece |
| `pen_11_5mm` | 4 | Felt-tip pen, 11.5 mm barrel |
| `pen_9_4mm` | 1 | Felt-tip pen, 9.4 mm barrel |
| `pen_8mm` | 1 | Felt-tip pen, 8 mm barrel |
| `cable_motor_left` | 1 | Cable in its installed route |
| `cable_motor_right` | 1 | Cable in its installed route |
| `cable_lift_servo` | 1 | Cable in its installed route |
| `cable_turret_servo` | 1 | Cable in its installed route |
| `cable_hall_sensor` | 1 | Cable in its installed route |
| `cable_display` | 1 | Cable in its installed route |

## vendor/

Detailed models of the same parts from the manufacturers or from part libraries, copied unchanged from
the earlier four-pen changer. Nothing here uses them, and they sit on other axes than the files above.

| File | Part |
|---|---|
| `nema17_17HS08-1004S.step`, `nema17_17hs08.stl` | Stepper motor |
| `servo_mg90s.STEP`, `servo_mg90s.stl` | Servo MG90S |
| `bearing_623zz.stl` | Ball bearing |
| `gt2_pulley_16t_b5.stl` | GT2 pulley |

To turn a vendor STEP into an STL use `scripts/step2stl.py` in the root of the repository.
