#include <stdio.h>
#include <stdint.h>

/* ADC driver contract: temperature in signed tenths of one degree. */
static volatile int16_t samples[] = {235, -5, 0, -123, 32767, -32768};
void log_temperatures(void) {
    for (unsigned i = 0; i < sizeof(samples)/sizeof(samples[0]); ++i) {
        int value = samples[i];
        printf("%.1f C\n", (double)value / 10.0);
    }
    fflush(stdout);
}
