/**
 * Servos
 * PCA9685 over Wire; see Servos.h for what and why.
 *
 * Talked to directly rather than through a library: it is five registers, and
 * the library for it would bring its own idea of who owns the bus.
 *
 * @mc       ESP32S3
 * @author   Franz Kugler / franz _AT_ franz _MINUS_ kugler _DOT_ de
 * @version  1.0
 * @created  26.12.2026
 * @updated  26.12.2026
 */
#include "Servos.h"

#include <Wire.h>

#include "Board.h"
#include "LogBuffer.h"

namespace
{
    constexpr uint8_t REG_MODE1 = 0x00;
    constexpr uint8_t REG_MODE2 = 0x01;
    constexpr uint8_t REG_LED0 = 0x06;          // four registers per channel
    constexpr uint8_t REG_ALL_LED_OFF_H = 0xFD;
    constexpr uint8_t REG_PRESCALE = 0xFE;

    constexpr uint8_t MODE1_AI = 0x20;          // auto-increment
    constexpr uint8_t MODE1_SLEEP = 0x10;
    constexpr uint8_t MODE2_OUTDRV = 0x04;      // totem pole
    constexpr uint8_t FULL_OFF = 0x10;

    // 25 MHz internal oscillator, 4096 ticks per period:
    // round(25e6 / (4096 * 50 Hz)) - 1. One tick is 4.9 us, 0.44 degrees of a
    // hobby servo.
    constexpr uint8_t PRESCALE = 121;
    constexpr float TICKS_PER_US = 25.0f / (PRESCALE + 1);

    constexpr uint8_t CHANNELS = 4;
    constexpr uint16_t NOTHING = 0xFFFF;

    bool found = false;
    bool failing = false;   // so a broken bus is logged once, not per write
    uint16_t sent[CHANNELS] = {NOTHING, NOTHING, NOTHING, NOTHING};

    bool writeRegister(uint8_t reg, uint8_t value)
    {
        Wire.beginTransmission(Board::SERVO_ADDR);
        Wire.write(reg);
        Wire.write(value);
        return Wire.endTransmission() == 0;
    }
}

namespace Servos
{
    void begin()
    {
        Wire.beginTransmission(Board::SERVO_ADDR);
        if (Wire.endTransmission() != 0)
        {
            debugE("Servos: no PCA9685 at 0x%02X - the pen cannot move", Board::SERVO_ADDR);
            return;
        }

        // Everything off first: after a restart of the ESP32 alone the chip
        // still sends whatever it was told last. Then asleep, because the
        // prescaler can only be written while the oscillator is stopped.
        const bool ok = writeRegister(REG_ALL_LED_OFF_H, FULL_OFF) &&
                        writeRegister(REG_MODE1, MODE1_AI | MODE1_SLEEP) &&
                        writeRegister(REG_PRESCALE, PRESCALE) &&
                        writeRegister(REG_MODE2, MODE2_OUTDRV) &&
                        writeRegister(REG_MODE1, MODE1_AI);
        if (!ok)
        {
            debugE("Servos: the PCA9685 answered but did not take its configuration");
            return;
        }
        // The oscillator needs 500 us before the outputs may be used.
        delay(1);
        found = true;
        debugI("Servos: PCA9685 at 0x%02X", Board::SERVO_ADDR);
    }

    bool present()
    {
        return found;
    }

    bool write(uint8_t channel, float microseconds)
    {
        if (!found || channel >= CHANNELS) return false;

        const uint16_t ticks = (uint16_t)lroundf(constrain(microseconds, 0.0f, 3000.0f) * TICKS_PER_US);
        if (ticks == sent[channel]) return true;

        // On at 0, off at `ticks`. All four registers in one transfer: the
        // outputs change at its end, so no half-written width goes out.
        Wire.beginTransmission(Board::SERVO_ADDR);
        Wire.write((uint8_t)(REG_LED0 + 4 * channel));
        Wire.write((uint8_t)0);
        Wire.write((uint8_t)0);
        Wire.write((uint8_t)(ticks & 0xFF));
        Wire.write((uint8_t)(ticks >> 8));
        if (Wire.endTransmission() != 0)
        {
            if (!failing) debugE("Servos: the PCA9685 stopped answering");
            failing = true;
            return false;
        }
        failing = false;
        sent[channel] = ticks;
        return true;
    }
}
