// This is an example i took and used ai to make a function to show optimisation. This is eductional code, not for final project.

#include "pico/stdlib.h"

#define LED_DELAY_MS 250

int counter = 0; // Global var to test watchpoint.
int armed = 0; // only blink led when this is let to a non zero value.

// Claude made func to show of the loop_count in debug
static int compute_delay(int base, int loop) {
    int extra = loop % 4;          // repeats 0, 1, 2, 3
    return base + extra * 50;      // 250, 300, 350, 400 ms
}
// End of claude code

int main(void) {
    gpio_init(PICO_DEFAULT_LED_PIN);
    gpio_set_dir(PICO_DEFAULT_LED_PIN, GPIO_OUT);

    int loop_count = 0;     // USED: feeds the delay. Release keeps it, but only in a register.
    int unused_total = 0;   // NEVER READ: release deletes it completely.

    while (true) {
        loop_count++;
        unused_total += loop_count;   // written, never read -> dead code at -O3
        counter++;

        if (armed != 0) {
            int delay = compute_delay(LED_DELAY_MS, loop_count);

            gpio_put(PICO_DEFAULT_LED_PIN, 1);
            sleep_ms(delay);
            gpio_put(PICO_DEFAULT_LED_PIN, 0);
            sleep_ms(delay);
        }
        
    }
}
