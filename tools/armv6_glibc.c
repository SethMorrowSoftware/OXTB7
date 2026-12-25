/* OXTB7: what lets the ARMv6 build (tools/build-linux.sh --arch armv6) start
 * on Raspbian 9, from 2017: many a Raspberry Pi Zero still has the system it
 * was set up with.
 *
 * A program asks the C library for each function in the version that was the
 * newest where the program was linked, and does not start where the library
 * lacks one of them. The oldest Raspberry Pi OS there still are packages of
 * to link with is 11 (tools/raspbian_sysroot.py), with glibc 2.31. Of what
 * the engines, the externals and the libraries in them call, these functions
 * are all that Raspbian 9's glibc 2.24 has only in an older version, or not
 * at all. The linker (--wrap) turns every call of one into a call of the
 * __wrap_ function here. tools/armv6_check.py holds every file made to what
 * Raspbian 9 has, so a call of another such function fails the build. */

#include <errno.h>
#include <stdarg.h>
#include <stddef.h>
#include <string.h>
#include <sys/syscall.h>
#include <unistd.h>

/* glibc's first version on ARM's EABI, which has every one of these (the
 * test runs this file on its own machine, where it is another) */
#ifndef FIRST_GLIBC
#define FIRST_GLIBC "GLIBC_2.4"
#endif
#define OLD(m_function) __asm__(".symver old_" #m_function ", " #m_function "@" FIRST_GLIBC)

/* The newer versions give the same numbers and the same errno, sooner */
#define OLD_MATH_1(m_type, m_function) \
	OLD(m_function); \
	m_type old_##m_function(m_type); \
	m_type __wrap_##m_function(m_type x) { return old_##m_function(x); }

#define OLD_MATH_2(m_type, m_function) \
	OLD(m_function); \
	m_type old_##m_function(m_type, m_type); \
	m_type __wrap_##m_function(m_type x, m_type y) { return old_##m_function(x, y); }

OLD_MATH_1(double, exp)
OLD_MATH_1(double, exp2)
OLD_MATH_1(double, log)
OLD_MATH_2(double, pow)
OLD_MATH_1(float, expf)
OLD_MATH_2(float, powf)

/* fcntl64 is the name glibc 2.28 gave to what fcntl did until then, 64-bit
 * file locks included */
OLD(fcntl);
int old_fcntl(int fd, int command, ...);

int __wrap_fcntl(int fd, int command, ...)
{
	va_list arguments;
	va_start(arguments, command);
	void *argument = va_arg(arguments, void *);
	va_end(arguments);
	return old_fcntl(fd, command, argument);
}

int __wrap_fcntl64(int fd, int command, ...) __attribute__((alias("__wrap_fcntl")));

/* As glibc 2.25 brought them. (The kernel's getrandom is from 2014; without
 * it errno is ENOSYS, and the callers read /dev/urandom.) */
int __wrap_getentropy(void *buffer, size_t length)
{
	char *next = buffer;
	if (length > 256)
	{
		errno = EIO;
		return -1;
	}
	while (length > 0)
	{
		long got = syscall(SYS_getrandom, next, length, 0);
		if (got < 0 && errno == EINTR)
			continue;
		if (got <= 0)
			return -1;
		next += got;
		length -= got;
	}
	return 0;
}

void __wrap_explicit_bzero(void *buffer, size_t length)
{
	memset(buffer, 0, length);
	/* the compiler must take it that somebody reads the zeros */
	__asm__ __volatile__("" : : "r"(buffer) : "memory");
}
