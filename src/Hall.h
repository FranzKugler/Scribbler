/**
 * Hall
 * The linear hall sensor on J8 (SS49E or OH49E), which will tell the pen
 * changer which station is in front and how well it is centred (PLAN.md
 * section 7.5).
 *
 * Its output rests at half the supply and moves up or down with the pole and
 * the strength of the magnet, so one reading carries both.
 *
 * What it is not: able to tell whether a sensor is plugged in - an open input
 * reads some voltage too. And it knows nothing of stations; the changer that
 * will interpret the reading does not exist yet.
 *
 * @mc       ESP32S3
 * @author   Franz Kugler / franz _AT_ franz _MINUS_ kugler _DOT_ de
 * @version  1.0
 * @created  26.12.2026
 * @updated  26.12.2026
 */
#ifndef HALL_H
#define HALL_H

#include <Arduino.h>

namespace Hall
{
    void begin();

    /** The sensor's output now, averaged over a few samples [mV]. */
    int millivolts();

    /** What the sensor puts out with no magnet near it, nominally [mV]. */
    constexpr int REST_MV = 1650;   // half of the 3.3 V on J8
}

#endif
