// Assembly for checking, not for printing.
// Preview with F5 only. Bought parts come from ../vitamins. View > Animate indexes the turret.
include <config.scad>
use <tray.scad>
use <deck.scad>
use <drum.scad>
use <driver.scad>
use <tower.scad>
use <lever.scad>
use <sleeve.scad>
use <union_nut.scad>
use <pen_insert.scad>
use <belt_stop.scad>
use <axle_collar.scad>
use <retaining_ring.scad>
use <cover.scad>
use <display_clamp.scad>
use <roller_spacer.scad>
use <roller_cap.scad>
use <vitamins.scad>

/* [Motion] */
// Driver rotation from rest, 360 degrees = one pen further
driver_angle = 0;   // [0:1:360]
// Push the pen to the wall, only at rest
drawing = false;
// Explosion distance
explode = 0;          // [0:5:80]
show_deck = true;
show_cover = true;
show_vitamins = true;

w = $t > 0 ? $t * 360 : driver_angle;

// Drum angle from the driver position, ideal Geneva drive
function drum_angle(w) =
    let (a = w - 180)
    a <= -60 ? 0 : a >= 60 ? -60 :
    -30 - atan2(crank_r * sin(a), centre_dist - crank_r * cos(a));

stroke_mm = drawing ? 8 : 0;

color("Ivory") tray();
if (show_vitamins) tray_vitamins();

if (show_deck) translate([0, 0, explode]) {
    color("Ivory") deck();
    color("Ivory") tower();
    color("OrangeRed") translate([0, 32, 75.5]) rotate(drawing ? -13 : 11, [-1, 0, 0]) lever();
    if (show_vitamins) {
        deck_vitamins();
        // the rows show the lever at 11 degrees
        translate([0, 32, 75.5]) rotate(drawing ? -24 : 0, [-1, 0, 0]) translate([0, -32, -75.5]) lever_vitamins();
    }
    color("Ivory") for (s = [-1, 1]) translate([s * 60.3, -10.3, z_front_deck]) {
        roller_spacer();
        translate([0, 0, 6]) roller_cap();
    }
    color("OrangeRed") for (s = [-1, 1])
        translate([s * 65.3, -50, 36]) rotate(s > 0 ? 180 : 0) belt_stop();
}

translate([0, driver_y, explode]) rotate(180 + w) {
    color("Ivory") driver();
    // the rows show the driver at rest, that is turned by 180 degrees
    if (show_vitamins) rotate(-180) translate([0, -driver_y, 0]) driver_vitamins();
}

translate([0, drum_y, 2 * explode]) rotate(drum_angle(w)) {
    color("#232527") drum();
    color("Red") drum_numbers();
    if (show_vitamins) translate([0, -drum_y, 0]) {
        drum_vitamins();
        translate([0, 0, -stroke_mm]) pen_vitamins();
    }
    for (i = [0:pens - 1]) rotate(-i * 60) translate([0, pen_r, i == 0 ? -stroke_mm : 0]) {
        color("Ivory") translate([0, 0, explode / 2]) sleeve();
        color("OrangeRed") translate([0, 0, 15.8 - explode / 4]) retaining_ring();
        color("OrangeRed") translate([0, 0, explode]) pen_insert();
        translate([0, 0, 1.5 * explode]) {
            color("#232527") numbered_nut(i + 1);
            color("Red") nut_numbers(i + 1);
        }
    }
}
color("Ivory") translate([0, drum_y, 52.8 + 3 * explode]) rotate(-90) axle_collar();  // screw points right, between pens 2 and 3

if (show_cover) translate([0, 0, 5 * explode]) {
    color("Ivory") cover();
    color("OrangeRed") for (x = [-13, 13]) translate([x, display_y, cover_inner_z - 3.7]) display_clamp();
    if (show_vitamins) cover_vitamins();
}
