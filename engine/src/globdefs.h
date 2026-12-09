/* Copyright (C) 2003-2015 LiveCode Ltd.

This file is part of LiveCode.

LiveCode is free software; you can redistribute it and/or modify it under
the terms of the GNU General Public License v3 as published by the Free
Software Foundation.

LiveCode is distributed in the hope that it will be useful, but WITHOUT ANY
WARRANTY; without even the implied warranty of MERCHANTABILITY or
FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License
for more details.

You should have received a copy of the GNU General Public License
along with LiveCode.  If not see <http://www.gnu.org/licenses/>.  */

#ifndef __GLOBDEFS_H
#define __GLOBDEFS_H

////////////////////////////////////////////////////////////////////////////////

#if defined(TARGET_PLATFORM_WINDOWS)
#define _DESKTOP
#define _WINDOWS_DESKTOP
#ifndef _WINDOWS
#define _WINDOWS
#endif
#elif defined(TARGET_PLATFORM_MACOS_X)
#define _DESKTOP
#define _MAC_DESKTOP
#ifndef _MACOSX
#define _MACOSX
#endif

// [[ Tiger ]] The 10.4u SDK's AvailabilityMacros.h predates the named
//   constants for later releases; code that tests e.g.
//   MAC_OS_X_VERSION_MAX_ALLOWED > MAC_OS_X_VERSION_10_6 would otherwise
//   compare against 0 and take the wrong branch. Define the constants
//   so the comparisons evaluate against the true SDK value (1040).
#include <AvailabilityMacros.h>
#ifndef MAC_OS_X_VERSION_10_5
#define MAC_OS_X_VERSION_10_5 1050
#endif
#ifndef MAC_OS_X_VERSION_10_6
#define MAC_OS_X_VERSION_10_6 1060
#endif
#ifndef MAC_OS_X_VERSION_10_7
#define MAC_OS_X_VERSION_10_7 1070
#endif
#ifndef MAC_OS_X_VERSION_10_8
#define MAC_OS_X_VERSION_10_8 1080
#endif
#ifndef MAC_OS_X_VERSION_10_9
#define MAC_OS_X_VERSION_10_9 1090
#endif
#elif defined(TARGET_PLATFORM_LINUX) || defined(TARGET_PLATFORM_BSD)
#define _DESKTOP
#if defined(__HAIKU__)
#define _HAIKU_DESKTOP
#define _LINUX_DESKTOP
#ifndef __HAIKU__
#define __HAIKU__
#endif
#else
#define _LINUX_DESKTOP
#ifndef _LINUX
#define _LINUX
#endif
#if defined(TARGET_PLATFORM_BSD)
#ifndef BSD
#define BSD
#endif
#endif
#endif
#elif defined(TARGET_PLATFORM_MOBILE)

#ifndef _MOBILE
#define _MOBILE
#endif

#if defined(TARGET_SUBPLATFORM_IPHONE)
#define _IOS_MOBILE
#elif defined(TARGET_SUBPLATFORM_ANDROID)
#define _ANDROID_MOBILE
#endif

#endif

////////////////////////////////////////////////////////////////////////////////

#if defined(_MOBILE)

#undef _MACOSX
#undef _LINUX
#undef _WINDOWS

#elif defined(_SERVER)

#undef _MACOSX
#undef _LINUX
#undef _WINDOWS

#endif

#include "sysdefs.h"

////////////////////////////////////////////////////////////////////////////////

#ifndef __MCUTILITY_H
#include "mcutility.h"
#endif

////////////////////////////////////////////////////////////////////////////////

#endif
