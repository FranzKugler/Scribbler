/**
 * Hall
 * See Hall.h.
 *
 * @mc       ESP32S3
 * @author   Franz Kugler / franz _AT_ franz _MINUS_ kugler _DOT_ de
 * @version  1.0
 * @created  26.12.2026
 * @updated  26.12.2026
 */
#include "Hall.h"

#include "Board.h"

namespace
{
    // R24/C32 already filter the line at ~1.6 kHz; the averaging is for the
    // converter's own noise, a few millivolts per sample.
    constexpr int SAMPLES = 16;
}

namespace Hall
{
    void begin()
    {
        // The widest range, up to ~3.1 V. The sensor stays below that: it
        // does not reach its supply.
        analogSetPinAttenuation(Board::PEN_INDEX, ADC_11db);
    }

    int millivolts()
    {
        uint32_t sum = 0;
        for (int i = 0; i < SAMPLES; i++) sum += analogReadMilliVolts(Board::PEN_INDEX);
        return (int)(sum / SAMPLES);
    }
}
