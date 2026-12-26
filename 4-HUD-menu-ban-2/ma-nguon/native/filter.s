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
	.save	{r4, r5, r6, r7, r8, r9, r11, lr}
	push	{r4, r5, r6, r7, r8, r9, r11, lr}
	.pad	#40
	sub	sp, sp, #40
	add	r6, sp, #8
	mov	r9, r1
	mov	r4, r0
	mov	r7, r2
	mov	r0, r2
	mov	r1, r6
	mov	r2, #32
	bl	slurp
	cmp	r0, #29
	mov	r1, #15
	ldrbeq	r0, [sp, #8]
	cmpeq	r0, #118
	beq	.LBB0_12
.LBB0_2:
	ldr	r3, [r4]
	mov	r2, #1
	mov	r0, #0
	cmp	r3, #0
	bne	.LBB0_4
@ %bb.3:
	ldrh	r2, [r4, #4]
	cmp	r2, #0
	movwne	r2, #1
.LBB0_4:
	tst	r1, #8
	str	r2, [r9, #12]
	beq	.LBB0_6
@ %bb.5:
	and	r3, r1, #16
	and	r2, r2, r3, lsr #4
	cmp	r2, #1
	bne	.LBB0_7
.LBB0_6:
	mov	r2, #0
	strb	r2, [r4, #10]
	strh	r2, [r4, #8]
.LBB0_7:
	mov	r2, #0
	cmp	r0, #0
	bne	.LBB0_9
@ %bb.8:
	and	r0, r1, #4
	tst	r1, #2
	orr	r2, r0, #3
	movweq	r2, #1
.LBB0_9:
	ldr	r0, [r9]
	cmp	r0, #0
	ldrne	r0, [r9, #4]
	cmpne	r0, r2
	bne	.LBB0_11
.LBB0_10:
	mov	r0, #1
	ldr	r1, [r9, #8]
	str	r0, [r9]
	ldrb	r0, [r4, #11]
	str	r2, [r9, #4]
	add	r1, r1, r0
	sub	r2, r0, #8
	cmp	r1, #7
	addhi	r1, r1, #249
	cmn	r2, #7
	movlo	r1, r0
	strb	r1, [r4, #11]
	add	sp, sp, #40
	pop	{r4, r5, r6, r7, r8, r9, r11, lr}
	bx	lr
.LBB0_11:
	ldr	r0, [r9, #8]
	add	r1, r0, #1
	cmp	r0, #5
	movwhi	r1, #0
	str	r1, [r9, #8]
	b	.LBB0_10
.LBB0_12:
	ldrb	r0, [sp, #9]
	cmp	r0, #50
	ldrbeq	r0, [sp, #36]
	cmpeq	r0, #10
	bne	.LBB0_2
@ %bb.13:
	ldrb	r0, [sp, #11]
	cmp	r0, #72
	bne	.LBB0_15
@ %bb.14:
	mov	r8, #17
	b	.LBB0_18
.LBB0_15:
	ldrb	r0, [sp, #11]
	mov	r8, #5
	cmp	r0, #65
	bne	.LBB0_18
@ %bb.16:
	add	r0, r7, #22
	add	r1, sp, #4
	mov	r2, #4
	bl	slurp
	cmp	r0, #1
	blt	.LBB0_18
@ %bb.17:
	ldrb	r0, [sp, #4]
	cmp	r0, #72
	moveq	r8, #17
.LBB0_18:
	add	r6, r6, r8
	mov	r2, #1
	mov	r7, #0
	mvn	r12, #47
	mov	r0, #0
	mov	r1, #0
.LBB0_19:                               @ =>This Inner Loop Header: Depth=1
	mov	r3, r6
	add	r0, r0, r0, lsl #2
	ldrb	r5, [r3, r7]!
	ldrb	r3, [r3, #6]
	sub	r5, r5, #48
	orr	r1, r1, r5, lsl r7
	add	r7, r7, #1
	uxtab	r3, r12, r3
	cmp	r3, #9
	add	r0, r3, r0, lsl #1
	movwhi	r2, #0
	cmp	r5, #1
	movwhi	r2, #0
	cmp	r7, #5
	bne	.LBB0_19
@ %bb.20:
	cmp	r2, #0
	moveq	r0, r2
	ldrb	r2, [sp, #10]
	movweq	r1, #15
	subs	r2, r2, #88
	movne	r2, r1
	tst	r2, #1
	cmpne	r0, #0
	bne	.LBB0_25
.LBB0_21:
	mov	r1, r2
.LBB0_22:
	tst	r1, #1
	bne	.LBB0_2
@ %bb.23:
	ldr	r0, [r4]
	cmp	r0, #0
	ldrheq	r0, [r4, #4]
	cmpeq	r0, #0
	beq	.LBB0_30
@ %bb.24:
	mov	r2, #0
	mov	r0, #1
	strb	r0, [r4, #6]
	strh	r2, [r4, #4]
	str	r2, [r4]
	b	.LBB0_4
.LBB0_25:
	ldrh	r3, [r4, #4]
	cmp	r3, #0
	beq	.LBB0_22
@ %bb.26:
	ldrb	r7, [r4, #6]
	sub	r1, r7, #1
	uxtb	r1, r1
	cmp	r1, #4
	bhs	.LBB0_28
@ %bb.27:
	ldr	r7, .LCPI0_0
.LPC0_0:
	add	r7, pc, r7
	ldr	r1, [r7, r1, lsl #2]
	b	.LBB0_29
.LBB0_28:
	mov	r1, #0
	cmp	r7, #5
	movweq	r1, #305
.LBB0_29:
	ldr	r7, [r9, #12]
	umull	r1, r3, r1, r3
	cmp	r7, #0
	addne	r0, r0, r0, lsr #3
	movw	r7, #10000
	umull	r0, r7, r0, r7
	subs	r0, r0, r1
	sbcs	r0, r7, r3
	biclo	r2, r2, #1
	b	.LBB0_21
.LBB0_30:
	mov	r2, #0
	mov	r0, #1
	b	.LBB0_4
	.p2align	2
@ %bb.31:
.LCPI0_0:
	.long	.Lswitch.table.hud_filter1-(.LPC0_0+8)
.Lfunc_end0:
	.size	hud_filter1, .Lfunc_end0-hud_filter1
	.cantunwind
	.fnend
                                        @ -- End function
	.p2align	2                               @ -- Begin function slurp
	.type	slurp,%function
	.code	32
slurp:                                  @ @slurp
	.fnstart
@ %bb.0:
	.save	{r7, lr}
	push	{r7, lr}
	mov	r12, r2
	mov	lr, r1
	mov	r7, #5
	mov	r1, #524288
	mov	r2, #0
	@APP
	svc	#0
	@NO_APP
	cmp	r0, #0
	bmi	.LBB1_2
@ %bb.1:
	mov	r3, r0
	mov	r7, #3
	mov	r1, lr
	mov	r2, r12
	@APP
	svc	#0
	@NO_APP
	mov	r12, r0
	mov	r7, #6
	mov	r0, r3
	mov	r1, #0
	mov	r2, #0
	@APP
	svc	#0
	@NO_APP
	mov	r0, r12
	pop	{r7, pc}
.LBB1_2:
	mvn	r0, #0
	pop	{r7, pc}
.Lfunc_end1:
	.size	slurp, .Lfunc_end1-slurp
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
	bxeq	lr
.LBB2_1:
	.save	{r4, r5, r6, r7, r8, r9, r10, r11, lr}
	push	{r4, r5, r6, r7, r8, r9, r10, r11, lr}
	.pad	#12
	sub	sp, sp, #12
	mov	r4, r0
	ldr	r0, [r1]
	mov	r10, r1
	cmp	r0, #0
	beq	.LBB2_6
@ %bb.2:
	ldr	r0, [r10, #4]
	tst	r0, #2
	bne	.LBB2_4
@ %bb.3:
	str	r2, [r4]
	b	.LBB2_5
.LBB2_4:
	tst	r0, #4
	ldrne	r6, [r4]
	cmpne	r6, #0
	bne	.LBB2_7
.LBB2_5:
	ldrb	r0, [r4, #4]
	ldr	r1, [r10, #8]
	sub	r2, r0, #8
	add	r1, r1, r0
	cmp	r1, #7
	addhi	r1, r1, #249
	cmn	r2, #7
	movlo	r1, r0
	strb	r1, [r4, #4]
.LBB2_6:
	add	sp, sp, #12
	pop	{r4, r5, r6, r7, r8, r9, r10, r11, lr}
	bx	lr
.LBB2_7:
	mov	r1, #0
.LBB2_8:                                @ =>This Inner Loop Header: Depth=1
	mov	r0, r1
	ldrb	r1, [r6, r1]
	cmp	r1, #0
	beq	.LBB2_10
@ %bb.9:                                @   in Loop: Header=BB2_8 Depth=1
	add	r1, r0, #1
	cmp	r0, #256
	blo	.LBB2_8
.LBB2_10:
	cmp	r0, #255
	bhi	.LBB2_5
@ %bb.11:
	ldrb	r11, [r6]
	add	r5, r10, #16
	cmp	r11, #0
	beq	.LBB2_28
@ %bb.12:
	add	r0, r2, #2
	str	r0, [sp]                        @ 4-byte Spill
	mov	r8, #0
	mov	r0, r6
	mov	r9, #0
.LBB2_13:                               @ =>This Loop Header: Depth=1
                                        @     Child Loop BB2_19 Depth 2
	cmp	r8, #0
	ldrbne	r1, [r0, #-1]
	orrne	r1, r1, #8
	cmpne	r1, #40
	bne	.LBB2_23
@ %bb.14:                               @   in Loop: Header=BB2_13 Depth=1
	ldr	r1, [sp]                        @ 4-byte Reload
	add	r3, sp, #8
	mov	r2, #0
	bl	match
	cmp	r0, #0
	beq	.LBB2_23
@ %bb.15:                               @   in Loop: Header=BB2_13 Depth=1
	mov	r7, r0
	ldr	r0, [sp, #8]
	add	r8, r0, r8
	ldrb	r0, [r7, #2]
	cmp	r0, #46
	bne	.LBB2_17
@ %bb.16:                               @   in Loop: Header=BB2_13 Depth=1
	ldr	r1, [sp]                        @ 4-byte Reload
	add	r0, r6, r8
	add	r3, sp, #4
	mov	r2, #2
	bl	match
	cmp	r0, #0
	bne	.LBB2_25
.LBB2_17:                               @   in Loop: Header=BB2_13 Depth=1
	mov	r12, r5
	mov	r5, #0
	str	r5, [sp, #4]
	ldrb	r1, [r7]
	cmp	r1, #0
	beq	.LBB2_21
@ %bb.18:                               @   in Loop: Header=BB2_13 Depth=1
	add	r2, r12, r9
	add	r3, r7, #1
	mov	r0, #0
.LBB2_19:                               @   Parent Loop BB2_13 Depth=1
                                        @ =>  This Inner Loop Header: Depth=2
	strb	r1, [r2, r0]
	add	r5, r0, #1
	str	r5, [sp, #4]
	ldrb	r1, [r3, r0]
	mov	r0, r5
	cmp	r1, #0
	bne	.LBB2_19
@ %bb.20:                               @   in Loop: Header=BB2_13 Depth=1
	add	r9, r9, r5
.LBB2_21:                               @   in Loop: Header=BB2_13 Depth=1
	add	r0, r7, r5
	mov	r11, #32
	ldrb	r0, [r0, #-1]
	cmp	r0, #46
	bne	.LBB2_26
@ %bb.22:                               @   in Loop: Header=BB2_13 Depth=1
	mov	r5, r12
	b	.LBB2_24
.LBB2_23:                               @   in Loop: Header=BB2_13 Depth=1
	add	r8, r8, #1
.LBB2_24:                               @   in Loop: Header=BB2_13 Depth=1
	strb	r11, [r5, r9]
	add	r9, r9, #1
.LBB2_25:                               @   in Loop: Header=BB2_13 Depth=1
	mov	r0, r6
	ldrb	r11, [r0, r8]!
	cmp	r11, #0
	bne	.LBB2_13
	b	.LBB2_27
.LBB2_26:                               @   in Loop: Header=BB2_13 Depth=1
	ldrb	r0, [r6, r8]
	mov	r5, r12
	sub	r0, r0, #58
	cmn	r0, #11
	bls	.LBB2_24
	b	.LBB2_25
.LBB2_27:
	mov	r0, #0
	cmp	r9, r8
	strb	r0, [r5, r9]
	strne	r5, [r4]
	b	.LBB2_5
.LBB2_28:
	mov	r0, #0
	strb	r0, [r5]
	b	.LBB2_5
.Lfunc_end2:
	.size	hud_filter2, .Lfunc_end2-hud_filter2
	.cantunwind
	.fnend
                                        @ -- End function
	.p2align	2                               @ -- Begin function match
	.type	match,%function
	.code	32
match:                                  @ @match
	.fnstart
@ %bb.0:
	.save	{r4, r5, r11, lr}
	push	{r4, r5, r11, lr}
	ldrb	lr, [r1]
	cmp	lr, #0
	beq	.LBB3_9
.LBB3_1:                                @ =>This Loop Header: Depth=1
                                        @     Child Loop BB3_2 Depth 2
                                        @     Child Loop BB3_6 Depth 2
                                        @     Child Loop BB3_7 Depth 2
	add	r4, r1, #1
	mov	r12, #0
.LBB3_2:                                @   Parent Loop BB3_1 Depth=1
                                        @ =>  This Inner Loop Header: Depth=2
	ldrb	r5, [r0, r12]
	cmp	r5, lr
	bne	.LBB3_6
@ %bb.3:                                @   in Loop: Header=BB3_2 Depth=2
	ldrb	lr, [r4, r12]
	add	r12, r12, #1
	cmp	lr, #0
	bne	.LBB3_2
@ %bb.4:                                @   in Loop: Header=BB3_1 Depth=1
	ldrb	r5, [r0, r12]
	cmp	r5, #0
	beq	.LBB3_6
@ %bb.5:                                @   in Loop: Header=BB3_1 Depth=1
	cmp	r2, #0
	beq	.LBB3_10
.LBB3_6:                                @   Parent Loop BB3_1 Depth=1
                                        @ =>  This Inner Loop Header: Depth=2
	ldrb	r5, [r1], #1
	cmp	r5, #0
	bne	.LBB3_6
.LBB3_7:                                @   Parent Loop BB3_1 Depth=1
                                        @ =>  This Inner Loop Header: Depth=2
	ldrb	r5, [r1], #1
	cmp	r5, #0
	bne	.LBB3_7
@ %bb.8:                                @   in Loop: Header=BB3_1 Depth=1
	ldrb	lr, [r1]
	subs	r2, r2, #1
	mov	r12, #0
	movlo	r2, r12
	cmp	lr, #0
	beq	.LBB3_11
	b	.LBB3_1
.LBB3_9:
	mov	r12, #0
	b	.LBB3_11
.LBB3_10:
	add	r0, r1, r12
	str	r12, [r3]
	add	r12, r0, #1
.LBB3_11:
	mov	r0, r12
	pop	{r4, r5, r11, pc}
.Lfunc_end3:
	.size	match, .Lfunc_end3-match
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

