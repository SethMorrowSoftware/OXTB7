/*
 * Copyright 2013 Google Inc.
 *
 * Use of this source code is governed by a BSD-style license that can be
 * found in the LICENSE file.
 */

#ifndef SkAtomics_darwin_DEFINED
#define SkAtomics_darwin_DEFINED

/** Darwin OSAtomic-based atomics (ppc/ppc64/i386) for compilers without
    the GCC 4.1 __sync builtins (e.g. gcc-4.0 on Mac OS X 10.4). */

#include <stdint.h>
#include <libkern/OSAtomic.h>

static inline __attribute__((always_inline)) int32_t sk_atomic_inc(int32_t* addr) {
    /* OSAtomicAdd32 returns the value AFTER the add; __sync_fetch_and_add
       returns the value BEFORE. Adjust accordingly. */
    return OSAtomicAdd32Barrier(1, addr) - 1;
}

static inline __attribute__((always_inline)) int32_t sk_atomic_add(int32_t* addr, int32_t inc) {
    return OSAtomicAdd32Barrier(inc, addr) - inc;
}

static inline __attribute__((always_inline)) int32_t sk_atomic_dec(int32_t* addr) {
    return OSAtomicAdd32Barrier(-1, addr) + 1;
}

static inline __attribute__((always_inline)) void sk_membar_acquire__after_atomic_dec() {
    OSMemoryBarrier();
}

static inline __attribute__((always_inline)) int32_t sk_atomic_conditional_inc(int32_t* addr) {
    int32_t value = *addr;

    while (true) {
        if (value == 0) {
            return 0;
        }

        if (OSAtomicCompareAndSwap32Barrier(value, value + 1, addr)) {
            return value;
        }

        value = *addr;
    }
}

static inline __attribute__((always_inline)) void sk_membar_acquire__after_atomic_conditional_inc() {
    OSMemoryBarrier();
}

#endif
