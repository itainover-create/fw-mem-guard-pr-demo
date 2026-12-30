#include <stdio.h>
#include <stdint.h>

/* ADC driver contract: temperature in signed tenths of one degree. */
static volatile int16_t samples[] = {235, -5, 0, -123, 32767, -32768};
void log_temperatures(void) {
    for (unsigned i = 0; i < sizeof(samples)/sizeof(samples[0]); ++i) {
        int value = samples[i];
        /* Widen to int before negation, including at the int16 minimum. */
        unsigned magnitude = value < 0 ? (unsigned)(-value) : (unsigned)value;
        printf("%s%u.%u C\n", value < 0 ? "-" : "", magnitude / 10u, magnitude % 10u);
    }
    fflush(stdout);
}
