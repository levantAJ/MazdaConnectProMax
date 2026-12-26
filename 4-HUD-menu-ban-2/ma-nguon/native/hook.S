@ Entered from the two "bx r12" sites: r0-r3 and [sp] are the arguments,
@ r12 the OEM function, lr the return address. STATE and BASE come from build.py.
    .syntax unified
    .arch armv7-a
    .text
    .arm
    .globl hook1, hook2
hook1:
    push {r0-r3, r12, lr}
    mov r0, r1
    ldr r1, 3f
1:  add r1, pc, r1
    adr r2, cfgpath
    bl hud_filter1
    pop {r0-r3, r12, lr}
    bx r12
hook2:
    push {r0-r3, r12, lr}
    mov r0, r1
    ldr r1, 4f
2:  add r1, pc, r1
    adr r2, blank
    bl hud_filter2
    pop {r0-r3, r12, lr}
    bx r12
3:  .word STATE - (BASE + (1b - hook1) + 8)
4:  .word STATE - (BASE + (2b - hook1) + 8)
cfgpath: .asciz "/tmp/hud-menu/hud.cfg"
    .asciz "/tmp/hud-menu/auto"
    .align 2
blank: .asciz " "
    .include "native/names.s"
    .byte 0
    .align 2
    .include "native/filter.s"
