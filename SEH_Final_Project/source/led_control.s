/* led_control.s
 * LED control module in GNU assembly for Cortex-M4
 * - setup(): initialize GPIO for RGB LED
 * - func_led_on(): turn LED(s) ON
 * - func_led_off(): turn LED(s) OFF
 * - func_led_alert_pattern(): flashing pattern for MISSED reminder
 */

.syntax unified
.cpu cortex-m4
.thumb

.text

/******************************************************************************/
/* void setup(void);
 * - Enable PORTA/C/E clocks
 * - Configure LED pins as GPIO
 * - Set GPIO direction to output
 */
.global setup
.type setup, %function

setup:
    /* SIM_SCGC5: enable clocks for PORTC, PORTA, PORTE */
    ldr r1, =0x40048038          @ SIM_SCGC5
    ldr r0, [r1]
    orr r0, r0, #(1 << 11)       @ PORTC clock
    orr r0, r0, #(1 << 9)        @ PORTA clock
    orr r0, r0, #(1 << 13)       @ PORTE clock
    str r0, [r1]

    /* PORTx_PCRy: set MUX = 1 (GPIO) -> 0x00000100 */
    ldr r1, =0x4004B024          @ PORTC_PCR9  (RED)
    movs r0, #0x01
    lsls r0, r0, #8              @ r0 = 0x00000100
    str  r0, [r1]

    ldr r1, =0x4004902C          @ PORTA_PCR11 (BLUE)
    movs r0, #0x01
    lsls r0, r0, #8
    str  r0, [r1]

    ldr r1, =0x4004D018          @ PORTE_PCR6  (GREEN)
    movs r0, #0x01
    lsls r0, r0, #8
    str  r0, [r1]

    /* GPIOx_PDDR: set pins as outputs */
    ldr r1, =0x400FF094          @ GPIOC_PDDR
    movs r0, #0
    orr  r0, r0, #(1 << 9)       @ RED = PTC9
    str  r0, [r1]

    ldr r1, =0x400FF014          @ GPIOA_PDDR
    movs r0, #0
    orr  r0, r0, #(1 << 11)      @ BLUE = PTA11
    str  r0, [r1]

    ldr r1, =0x400FF114          @ GPIOE_PDDR
    movs r0, #0
    orr  r0, r0, #(1 << 6)       @ GREEN = PTE6
    str  r0, [r1]

    bx   lr

/******************************************************************************/
/* void func_led_on(void);
 * Turn all three LEDs ON (active LOW: write 1 to PCOR to clear bits).
 */
.global func_led_on
.type func_led_on, %function

func_led_on:
    /* RED ON */
    ldr  r1, =0x400FF088         @ GPIOC_PCOR
    movs r0, #(1 << 9)
    str  r0, [r1]

    /* BLUE ON */
    ldr  r1, =0x400FF008         @ GPIOA_PCOR
    movs r0, #(1 << 11)
    str  r0, [r1]

    /* GREEN ON */
    ldr  r1, =0x400FF108         @ GPIOE_PCOR
    movs r0, #(1 << 6)
    str  r0, [r1]

    bx   lr

/******************************************************************************/
/* void func_led_off(void);
 * Turn all three LEDs OFF (write 1 to PSOR).
 */
.global func_led_off
.type func_led_off, %function

func_led_off:
    /* RED OFF */
    ldr  r1, =0x400FF084         @ GPIOC_PDOR
    movs r0, #(1 << 9)
    str  r0, [r1]

    /* BLUE OFF */
    ldr  r1, =0x400FF004         @ GPIOA_PDOR
    movs r0, #(1 << 11)
    str  r0, [r1]

    /* GREEN OFF */
    ldr  r1, =0x400FF104         @ GPIOE_PDOR
    movs r0, #(1 << 6)
    str  r0, [r1]

    bx   lr

/******************************************************************************/
/* void delay_loop(uint32_t count);
 * r0 = count
 * Busy-wait loop used for simple LED delays.
 */
.global delay_loop
.type delay_loop, %function

delay_loop:
1:
    cmp   r0, #0
    beq   2f					//the next label named 2, forward
    subs  r0, r0, #1
    nop
    b     1b					// label 1, backward (the earlier occurrence).
2:
    bx    lr

/******************************************************************************/
/* void func_led_alert_pattern(void);
 * Flash pattern for missed reminder:
 *  - ensure BLUE is OFF
 *  - repeat 5x: RED on, delay, off; GREEN on, delay, off
 *  - END with RED ON (Option C)
 */
.global func_led_alert_pattern
.type func_led_alert_pattern, %function

func_led_alert_pattern:
    push  {r4, lr}


    movs  r4, #5                 @ 5 cycles of flashing

pattern_loop:
    /* RED ON */
    ldr   r1, =0x400FF088        @ GPIOC_PCOR
    movs  r0, #(1 << 9)
    str   r0, [r1]

    /* short delay */
    ldr   r0, =0xfFFF
    bl    delay_loop

    /* RED OFF */
    ldr   r1, =0x400FF084        @ GPIOC_PSOR
    movs  r0, #(1 << 9)
    str   r0, [r1]


    /* delay */
    ldr   r0, =0xFFFF
    bl    delay_loop

    /* GREEN OFF */
    ldr   r1, =0x400FF104        @ GPIOE_PSOR
    movs  r0, #(1 << 6)
    str   r0, [r1]

    /* next cycle */
    subs  r4, r4, #1
    bne   pattern_loop

    /* END STATE: RED ON, BLUE & GREEN OFF for clear missed status */
    /* BLUE OFF (already off, but enforce) */
    ldr   r1, =0x400FF004        @ GPIOA_PSOR
    movs  r0, #(1 << 11)
    str   r0, [r1]



    /* RED ON */
    ldr   r1, =0x400FF088        @ GPIOC_PCOR
    movs  r0, #(1 << 9)
    str   r0, [r1]

    pop   {r4, pc}
