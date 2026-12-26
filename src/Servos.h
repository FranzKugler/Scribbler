/**
 * Servos
 * The four servo outputs J4..J7: a PCA9685 on the I2C bus that turns a pulse
 * width in microseconds into a 50 Hz servo signal.
 *
 * The board gives the servos a chip of their own because the XIAO has no pins
 * left for them. Which servo does what is decided in Board.h, not here.
 *
 * What it is not: aware of angles, ramps or pens. That is Pen's business, and
 * a continuous-rotation servo has no angle to begin with.
 *
 * Only called from setup() and loop(), like everything else on the I2C bus.
 *
 * @mc       ESP32S3
 * @author   Franz Kugler / franz _AT_ franz _MINUS_ kugler _DOT_ de
 * @version  1.0
 * @created  26.12.2026
 * @updated  26.12.2026
 */
#ifndef SERVOS_H
#define SERVOS_H

#include <Arduino.h>

namespace Servos
{
    /**
     * Finds and configures the chip; every output is silent afterwards. A
     * servo without pulses is limp and stays where it is. Needs Wire running.
     */
    void begin();

    /** The chip answered at begin(). */
    bool present();

    /**
     * Pulse width of one output, channel 0..3 for J4..J7. Cheap to repeat: an
     * unchanged width is not sent again. False when the chip did not take it.
     */
    bool write(uint8_t channel, float microseconds);
}

#endif
