/*
 * SEH500 Final Project - Smart Medication Reminder
 * Uses:
 *  - SysTick interrupt for 1 ms time base
 *  - GPIO interrupts for SW2 (and SW3 if desired)
 *  - RGB LED via external assembly functions
 *  - Debug console UART for serial I/O
 */

#include <stdio.h>
#include "board.h"
#include "peripherals.h"
#include "pin_mux.h"
#include "clock_config.h"
#include "fsl_debug_console.h"
#include "fsl_gpio.h"

/* ---- External assembly functions (in led_control.s) ---- */
extern void setup(void);                  // Configure LED GPIO
extern void func_led_on(void);            // Turn LEDs ON
extern void func_led_off(void);           // Turn LEDs OFF
extern void func_led_alert_pattern(void); // Flash pattern for missed reminder

/* ---- Simple time base from SysTick ---- */
volatile uint32_t g_msTicks = 0;

/* Flags set by button ISRs */
volatile uint8_t g_sw2Pressed = 0;        // SW2: acknowledge reminder
volatile uint8_t g_sw3Pressed = 0;        // SW3: optional extra action

/* SysTick interrupt handler (1 ms tick) */
void SysTick_Handler(void)			// Suggested by chat gpt//
{
    g_msTicks++;
}

/* ---- Reminder data structures ---- */
typedef enum
{
    REMINDER_PENDING = 0,
    REMINDER_DONE    = 1,
    REMINDER_MISSED  = 2
} reminder_state_t;

typedef struct
{
    uint32_t         triggerTimeMs;   // When reminder should go off
    reminder_state_t state;           // Pending / Done / Missed
} reminder_t;

/* Demo: 3 reminders at 5s, 15s, 25s after reset */
#define NUM_REMINDERS       3u
#define ALERT_WINDOW_MS     5000u      // 5s window to press button

reminder_t g_reminders[NUM_REMINDERS] =
{
    {  5000u, REMINDER_PENDING },
    { 15000u, REMINDER_PENDING },
    { 25000u, REMINDER_PENDING }
};

uint8_t  g_currentReminderIndex = 0;
uint8_t  g_alertActive          = 0;
uint32_t g_alertDeadlineMs      = 0;

/* ---- Helper: get elapsed ms ---- */
static inline uint32_t GetTimeMs(void)
{
    return g_msTicks;
}

/* ---- Helper: simple blocking delay (ms, uses SysTick count) ---- */
static void DelayMs(uint32_t ms)
{
    uint32_t start = GetTimeMs();
    while ((GetTimeMs() - start) < ms)
    {
        __NOP();
    }
}

/* -------------------------------------------------------------------------
 *  GPIO Interrupt Handlers for SW2 and SW3
 *  Names must match the aliases defined in peripherals.h
 *  (e.g., #define SW2_GPIOD_IRQHandler PORTD_IRQHandler, etc.)
 * ------------------------------------------------------------------------- */
//
/* SW2 on PTD11: acknowledge reminder */
void SW2_GPIOD_IRQHandler(void)
{
    /* Clear interrupt flag for PTD11 */
    GPIO_PortClearInterruptFlags(GPIOD, 1U << 11U);

    /* Set flag: main loop will process this press */
    g_sw2Pressed = 1;
}

///* SW3 on PTA10: optional extra action (not required for basic demo) */
//void SW3_GPIOA_IRQHandler(void)
//{
//    /* Clear interrupt flag for PTA10 */
//    GPIO_PortClearInterruptFlags(GPIOA, 1U << 10U);
//
//    /* Set flag */
//    g_sw3Pressed = 1;
//}

/*
 * Main application entry point.
 */
int main(void)
{
    /* Init board hardware (pins, clocks, peripherals, debug console). */
    BOARD_InitBootPins();
    BOARD_InitBootClocks();
    BOARD_InitBootPeripherals();
#ifndef BOARD_INIT_DEBUG_CONSOLE_PERIPHERAL
    BOARD_InitDebugConsole();
#endif

    /* Configure LED GPIO via assembly function. */
    setup();
    func_led_off();  // Start with LED off

    /* Configure SysTick for 1 ms tick.
     * SystemCoreClock comes from clock_config / CMSIS.
     */
    if (SysTick_Config(SystemCoreClock / 1000u) != 0u)
    {
        /* Error: SysTick configuration failed */
        PRINTF("SysTick init failed!\r\n");
        while (1)
        {
            __NOP();
        }
    }

    PRINTF("\r\n=== Smart Medication Reminder Started ===\r\n");
    PRINTF("This demo will trigger 3 reminders at 5s, 15s, 25s.\r\n");
    PRINTF("Press SW2 within 5 seconds of each reminder to acknowledge it.\r\n");
    PRINTF("Otherwise, it will be marked as MISSED and the LED will flash.\r\n");

    /* show that RX works (serial receive) */
    PRINTF("\r\nPress any key in the terminal to start...\r\n");

    (void)GETCHAR();  // Wait for user input over UART
	printf("%d", g_sw2Pressed);

    PRINTF("Starting reminder schedule.\r\n");


    while (1)
    {
        /* If all reminders processed, print summary once and stay idle. */
        if (g_currentReminderIndex >= NUM_REMINDERS)
        {
            PRINTF("\r\nAll reminders processed.\r\n");
            PRINTF("Summary:\r\n");
            for (uint8_t i = 0; i < NUM_REMINDERS; i++)
            {
                PRINTF("  Reminder %d at %lus: ", i + 1,
                       (unsigned long)(g_reminders[i].triggerTimeMs / 1000u));
                if (g_reminders[i].state == REMINDER_DONE)
                    PRINTF("DONE\r\n");
                else if (g_reminders[i].state == REMINDER_MISSED)
                    PRINTF("MISSED\r\n");
                else
                    PRINTF("PENDING (unexpected)\r\n");
            }

            PRINTF("\r\nDemo finished. Reset board to run again.\r\n");
            while (1)
            {
                __WFI();  // sleep
            }
        }

        reminder_t *cur = &g_reminders[g_currentReminderIndex];
        uint32_t now = GetTimeMs();

        /* 1) Trigger reminder when its time comes and no alert is active */
        if (!g_alertActive &&
            (cur->state == REMINDER_PENDING) &&
            (now >= cur->triggerTimeMs))
        {
            g_alertActive     = 1;
            g_alertDeadlineMs = now + ALERT_WINDOW_MS;
            g_sw2Pressed      = 0;   // clear any old presses

            func_led_on();  // turn LED on as visual indicator

            PRINTF("\r\n[REMINDER] #%d is DUE at %lus.\r\n",
                   g_currentReminderIndex + 1,
                   (unsigned long)(cur->triggerTimeMs / 1000u));
            PRINTF("Please press SW2 within %lu seconds.\r\n",
                   (unsigned long)(ALERT_WINDOW_MS / 1000u));
//        	printf("%d", g_sw2Pressed);

        }

        /* 2) If alert is active, check for SW2 press or timeout */
        if (g_alertActive)
        {
            if (g_sw2Pressed)

            {
                /* Debounce: small delay and check that SW2 is still pressed
                 * (optional, but makes behaviour more stable)
                 */
                g_sw2Pressed = 0;
                DelayMs(30u);

                /* Acknowledged in time */
                cur->state      = REMINDER_DONE;
                g_alertActive   = 0;
                func_led_off();

                PRINTF("[ACK] Reminder #%d acknowledged at %lums.\r\n",
                       g_currentReminderIndex + 1,
                       (unsigned long)GetTimeMs());

                g_currentReminderIndex++;
                DelayMs(200u);

            }
            else if (GetTimeMs() >= g_alertDeadlineMs)
            {
                /* Time window expired: mark as missed */
                cur->state      = REMINDER_MISSED;
                g_alertActive   = 0;

                PRINTF("[MISS] Reminder #%d MISSED. Playing alert pattern.\r\n",
                       g_currentReminderIndex + 1);

                /* Flash LED alert pattern in assembly */
                func_led_alert_pattern();
                DelayMs(1200u);

                func_led_off();

                g_currentReminderIndex++;
            }
        }

        /* Optional: check SW3 flag (e.g., to print debug info / reset) */


        /* Small idle hint so the compiler doesn't optimize loop away */
        __NOP();
    }
    /* Should never reach here */
    return 0;
}
