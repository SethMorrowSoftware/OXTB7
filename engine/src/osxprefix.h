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

#include "globdefs.h"

#include <Carbon/Carbon.h>

// [[ Tiger ]] CGFloat was added to CoreGraphics in the 10.5 SDK for LP64;
//   on 10.4 the 32-bit types map onto the plain scalars.
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_5
typedef float CGFloat;
typedef int NSInteger;
typedef unsigned int NSUInteger;
#endif

// [[ Tiger ]] The Porter-Duff CGBlendMode enumerators were only exported in
//   the 10.5 SDK, but CGContextSetBlendMode dispatches on the numeric value
//   and 10.4's Quartz supports the full PDF blend set. The values match the
//   modern CGContext.h enum.
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_5
#ifndef kCGBlendModeClear
#define kCGBlendModeClear ((CGBlendMode)16)
#define kCGBlendModeCopy ((CGBlendMode)17)
#define kCGBlendModeSourceIn ((CGBlendMode)18)
#define kCGBlendModeSourceOut ((CGBlendMode)19)
#define kCGBlendModeSourceAtop ((CGBlendMode)20)
#define kCGBlendModeDestinationOver ((CGBlendMode)21)
#define kCGBlendModeDestinationIn ((CGBlendMode)22)
#define kCGBlendModeDestinationOut ((CGBlendMode)23)
#define kCGBlendModeDestinationAtop ((CGBlendMode)24)
#define kCGBlendModeXOR ((CGBlendMode)25)
#define kCGBlendModePlusDarker ((CGBlendMode)26)
#define kCGBlendModePlusLighter ((CGBlendMode)27)
#endif
#endif

// [[ Tiger ]] Audio formats added to CoreAudioTypes.h after 10.4; the
//   four-character-code values match the newer SDK definitions.
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_5
#ifndef kAudioFormatiLBC
#define kAudioFormatiLBC 'ilbc'
#define kAudioFormatMPEG4AAC_HE 'aach'
#define kAudioFormatMPEG4AAC_HE_V2 'aacp'
#define kAudioFormatMPEG4AAC_LD 'aacl'
#define kAudioFormatMPEG4AAC_ELD 'aace'
#define kAudioFormatMPEG4AAC_ELD_SBR 'aacf'
#define kAudioFormatMPEG4AAC_ELD_V2 'aacg'
#endif
#endif
#ifdef FEATURE_QUICKTIME
#include <QuickTime/QuickTime.h>
#endif

#include <unistd.h>

inline char *pStrcpy(unsigned char *dest, const unsigned char *src)
{
	memmove(dest, src, (long)*src + 1);
	return (char*)dest;
}

inline unsigned char *c2pstr(char *str)
{
	size_t t_len = strlen(str);
	if (t_len > 255) t_len = 255;
	memmove(str + 1, str, t_len);
	str[0] = (unsigned char)t_len;
	return (unsigned char *)str;
}

inline char *p2cstr(unsigned char *str)
{
	size_t t_len = str[0];
	memmove(str, str + 1, t_len);
	str[t_len] = '\0';
	return (char *)str;
}

inline void p2cstrcpy(char *dest, const unsigned char *src)
{
	size_t t_len = src[0];
	memmove(dest, src + 1, t_len);
	dest[t_len] = '\0';
}

inline void c2pstrcpy(unsigned char *dest, const char *src)
{
	size_t t_len = strlen(src);
	if (t_len > 255) t_len = 255;
	dest[0] = (unsigned char)t_len;
	memmove(dest + 1, src, t_len);
}

#ifdef __LP64__
#define typeLongInteger     typeSInt32
#define typeShortFloat      typeIEEE32BitFloatingPoint
#define typeLongFloat       typeIEEE64BitFloatingPoint
#define typeMagnitude       typeUInt32
#define typeFSS             typeFileURL
#endif

extern OSErr MCS_path2FSSpec(const char *fname, FSSpec *fspec);
extern OSErr MCS_path2FSSpec(MCStringRef p_filename, FSSpec *fspec);

extern OSErr MCS_fsref_to_fsspec(const FSRef *p_fsref, FSSpec *r_fsspec);

extern OSErr MCS_mac_pathtoref(MCStringRef p_path, FSRef& r_ref);
extern bool MCS_mac_fsref_to_path(FSRef& p_ref, MCStringRef& r_path);

extern bool MCS_mac_openresourcefile_with_path(MCStringRef p_path, SInt8 p_permission, bool p_create, SInt16& r_fork_ref, MCStringRef& r_error);
extern void MCS_mac_closeresourcefile(SInt16 p_fork_ref);

extern bool MCS_mac_FSSpec2path(FSSpec *fileSpec, MCStringRef &r_path);

class MCMacOSXTransferData;
