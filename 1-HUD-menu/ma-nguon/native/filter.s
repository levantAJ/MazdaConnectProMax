	.text
	.p2align	2
	.type	hud_filter1,%function
	.code	32
hud_filter1:                            @ @hud_filter1
	.fnstart
@ %bb.0:
	cmp	r0, #0
	bxeq	lr
.LBB0_1:
	.save	{r4, r5, r6, r7, r8, lr}
	push	{r4, r5, r6, r7, r8, lr}
	.pad	#48
	sub	sp, sp, #48
	mov	r5, r2
	mov	r12, r0
	mov	r0, r5
	mov	r3, r1
	mov	r7, #5
	mov	r1, #524288
	mov	r2, #0
	@APP
	svc	#0
	@NO_APP
	mov	r6, #2
	mov	r8, #1
	cmp	r0, #0
	bmi	.LBB0_5
@ %bb.2:
	mov	lr, sp
	mov	r5, r0
	mov	r7, #3
	mov	r1, lr
	mov	r2, #48
	@APP
	svc	#0
	@NO_APP
	mov	r4, r0
	mov	r0, r5
	mov	r7, #6
	mov	r1, #0
	mov	r2, #0
	@APP
	svc	#0
	@NO_APP
	sub	r0, r4, #16
	cmp	r0, #31
	bhi	.LBB0_5
@ %bb.3:
	add	r0, r4, lr
	ldrb	r0, [r0, #-1]
	cmp	r0, #10
	bne	.LBB0_5
@ %bb.4:
	ldrb	r0, [sp]
	cmp	r0, #110
	ldrbeq	r0, [sp, #1]
	cmpeq	r0, #61
	beq	.LBB0_8
.LBB0_5:
	orr	r0, r6, r8
	ldr	r1, [r3]
	cmp	r1, #0
	add	sp, sp, #48
	pop	{r4, r5, r6, r7, r8, lr}
	ldrne	r1, [r3, #4]
	cmpne	r1, r0
	bne	.LBB0_7
.LBB0_6:
	str	r0, [r3, #4]
	mov	r0, #1
	str	r0, [r3]
	ldrb	r0, [r12, #11]
	ldr	r1, [r3, #8]
	sub	r2, r0, #8
	add	r1, r1, r0
	cmp	r1, #7
	addhi	r1, r1, #249
	cmn	r2, #7
	movlo	r1, r0
	strb	r1, [r12, #11]
	bx	lr
.LBB0_7:
	ldr	r1, [r3, #8]
	add	r2, r1, #1
	cmp	r1, #5
	movwhi	r2, #0
	str	r2, [r3, #8]
	b	.LBB0_6
.LBB0_8:
	ldrb	r0, [sp, #4]
	cmp	r0, #114
	ldrbeq	r0, [sp, #5]
	cmpeq	r0, #61
	bne	.LBB0_5
@ %bb.9:
	ldrb	r0, [sp, #8]
	cmp	r0, #100
	ldrbeq	r0, [sp, #9]
	cmpeq	r0, #61
	bne	.LBB0_5
@ %bb.10:
	movw	r2, #34463
	mov	r1, #10
	mov	r0, #0
	movt	r2, #1
.LBB0_11:                               @ =>This Inner Loop Header: Depth=1
	ldrb	r5, [lr, r1]
	cmp	r5, #48
	blo	.LBB0_15
@ %bb.12:                               @   in Loop: Header=BB0_11 Depth=1
	ldrb	r5, [lr, r1]
	cmp	r5, #57
	cmpls	r0, r2
	bhi	.LBB0_15
@ %bb.13:                               @   in Loop: Header=BB0_11 Depth=1
	ldrb	r5, [lr, r1]
	add	r0, r0, r0, lsl #2
	add	r1, r1, #1
	cmp	r4, r1
	add	r0, r5, r0, lsl #1
	sub	r0, r0, #48
	bne	.LBB0_11
@ %bb.14:
	mov	r1, r4
.LBB0_15:
	cmp	r1, #11
	blo	.LBB0_5
@ %bb.16:
	add	r2, r1, #5
	cmp	r2, r4
	ldrbeq	r2, [lr, r1]
	cmpeq	r2, #32
	bne	.LBB0_5
@ %bb.17:
	add	r2, r1, lr
	ldrb	r1, [r2, #1]
	cmp	r1, #115
	ldrbeq	r1, [r2, #2]
	cmpeq	r1, #61
	bne	.LBB0_5
@ %bb.18:
	ldrb	r5, [sp, #2]
	ldrb	lr, [sp, #6]
	ldrb	r2, [r2, #3]
	subs	r6, r5, #48
	movwne	r6, #1
	cmp	r5, #48
	beq	.LBB0_24
@ %bb.19:
	cmp	r0, #0
	ldrhne	r5, [r12, #4]
	cmpne	r5, #0
	beq	.LBB0_24
@ %bb.20:
	ldrb	r4, [r12, #6]
	sub	r6, r4, #1
	uxtb	r6, r6
	cmp	r6, #4
	bhs	.LBB0_22
@ %bb.21:
	ldr	r4, .LCPI0_0
.LPC0_0:
	add	r4, pc, r4
	ldr	r6, [r4, r6, lsl #2]
	b	.LBB0_23
.LBB0_22:
	mov	r6, #0
	cmp	r4, #5
	movweq	r6, #305
.LBB0_23:
	umull	r5, r4, r6, r5
	movw	r6, #10000
	umull	r0, r1, r0, r6
	mov	r6, #0
	subs	r0, r0, r5
	sbcs	r0, r1, r4
	movwhs	r6, #1
.LBB0_24:
	cmp	r2, #48
	moveq	r0, #0
	strbeq	r0, [r12, #10]
	strheq	r0, [r12, #8]
	cmp	r6, #0
	beq	.LBB0_26
@ %bb.25:
	uxtb	r0, lr
	subs	r6, r0, #48
	movwne	r6, #2
	b	.LBB0_5
.LBB0_26:
	ldr	r0, [r12]
	cmp	r0, #0
	ldrheq	r0, [r12, #4]
	cmpeq	r0, #0
	beq	.LBB0_28
@ %bb.27:
	mov	r8, #0
	mov	r0, #1
	strb	r0, [r12, #6]
	mov	r6, #0
	strh	r8, [r12, #4]
	str	r8, [r12]
	b	.LBB0_5
.LBB0_28:
	mov	r8, #0
	mov	r6, #0
	b	.LBB0_5
	.p2align	2
@ %bb.29:
.LCPI0_0:
	.long	.Lswitch.table.hud_filter1-(.LPC0_0+8)
.Lfunc_end0:
	.size	hud_filter1, .Lfunc_end0-hud_filter1
	.cantunwind
	.fnend
                                        @ -- End function
	.p2align	2
	.type	hud_filter2,%function
	.code	32
hud_filter2:                            @ @hud_filter2
	.fnstart
@ %bb.0:
	cmp	r0, #0
	ldrne	r3, [r1]
	cmpne	r3, #0
	bne	.LBB1_2
@ %bb.1:
	bx	lr
.LBB1_2:
	ldrb	r3, [r1, #4]
	ldr	r1, [r1, #8]
	tst	r3, #2
	streq	r2, [r0]
	ldrb	r2, [r0, #4]
	add	r1, r1, r2
	sub	r3, r2, #8
	cmp	r1, #7
	addhi	r1, r1, #249
	cmn	r3, #7
	movlo	r1, r2
	strb	r1, [r0, #4]
	bx	lr
.Lfunc_end1:
	.size	hud_filter2, .Lfunc_end1-hud_filter2
	.cantunwind
	.fnend
                                        @ -- End function
	.type	.Lswitch.table.hud_filter1,%object @ @switch.table.hud_filter1
	.p2align	2, 0x0
.Lswitch.table.hud_filter1:
	.long	1000                            @ 0x3e8
	.long	1609344                         @ 0x188e80
	.long	1000000                         @ 0xf4240
	.long	914                             @ 0x392
	.size	.Lswitch.table.hud_filter1, 16

