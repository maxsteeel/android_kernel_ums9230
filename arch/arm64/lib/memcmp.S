/* SPDX-License-Identifier: GPL-2.0-only */
/*
 * memcmp - compare memory
 *
 * Copyright (c) 2013-2022, Arm Limited.
 *
 * Adapted from the original at:
 * https://github.com/ARM-software/optimized-routines/blob/5288c42/string/aarch64/memcmp.S
 */

/* Assumptions:
 *
 * ARMv8-a, AArch64, unaligned accesses.
 */

#include <linux/linkage.h>
#include <asm/assembler.h>

#define src1	x0
#define src2	x1
#define limit	x2
#define result	w0

#define data1	x3
#define data1w	w3
#define data2	x4
#define data2w	w4
#define data3	x5
#define data3w	w5
#define data4	x6
#define data4w	w6
#define tmp	x6
#define src1end	x7
#define src2end	x8

SYM_FUNC_START_WEAK_PI(memcmp)
	cmp	limit, 16
	b.lo	.Lless16
	ldp	data1, data3, [src1]
	ldp	data2, data4, [src2]
	ccmp	data1, data2, 0, ne
	ccmp	data3, data4, 0, eq
	b.ne	.Lreturn2

	add	src1end, src1, limit
	add	src2end, src2, limit
	cmp	limit, 32
	b.ls	.Llast_bytes
	sub	limit, limit, 32

	.p2align 4
.Lloop32:
	ldp	data1, data3, [src1, 16]
	ldp	data2, data4, [src2, 16]
	cmp	data1, data2
	ccmp	data3, data4, 0, eq
	b.ne	.Lreturn2
	cmp	limit, 16
	b.ls	.Llast_bytes

	ldp	data1, data3, [src1, 32]
	ldp	data2, data4, [src2, 32]
	cmp	data1, data2
	ccmp	data3, data4, 0, eq
	b.ne	.Lreturn2
	add	src1, src1, 32
	add	src2, src2, 32
.Llast64:
	subs	limit, limit, 32
	b.hi	.Lloop32

	/* Compare last 1-16 bytes using unaligned access.  */
.Llast_bytes:
	ldp	data1, data3, [src1end, -16]
	ldp	data2, data4, [src2end, -16]
.Lreturn2:
	cmp	data1, data2
	csel	data1, data1, data3, ne
	csel	data2, data2, data4, ne

	/* Compare data bytes and set return value to 0, -1 or 1.  */
.Lreturn:
#ifndef CONFIG_CPU_BIG_ENDIAN
	rev	data1, data1
	rev	data2, data2
#endif
	cmp	data1, data2
	cset	result, ne
	cneg	result, result, lo
	ret

	.p2align 4
.Lless16:
	add	src1end, src1, limit
	add	src2end, src2, limit
	tbz	limit, 3, .Lless8
	ldr	data1, [src1]
	ldr	data2, [src2]
	ldr	data3, [src1end, -8]
	ldr	data4, [src2end, -8]
	b	.Lreturn2

	.p2align 4
.Lless8:
	tbz	limit, 2, .Lless4
	ldr	data1w, [src1]
	ldr	data2w, [src2]
	ldr	data3w, [src1end, -4]
	ldr	data4w, [src2end, -4]
	b	.Lreturn2

.Lless4:
	tbz	limit, 1, .Lless2
	ldrh	data1w, [src1]
	ldrh	data2w, [src2]
	cmp	data1w, data2w
	b.ne	.Lreturn
.Lless2:
	mov	result, 0
	tbz	limit, 0, .Lreturn_zero
	ldrb	data1w, [src1end, -1]
	ldrb	data2w, [src2end, -1]
	sub	result, data1w, data2w
.Lreturn_zero:
	ret
SYM_FUNC_END_PI(memcmp)
EXPORT_SYMBOL_NOKASAN(memcmp)
