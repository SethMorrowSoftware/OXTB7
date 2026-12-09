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

#include <Cocoa/Cocoa.h>

#include <AudioToolbox/AudioToolbox.h>
// [[ Tiger ]] The classic HAL property API lives in CoreAudio.framework.
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_6
#include <CoreAudio/CoreAudio.h>
#endif

#include "platform.h"
#include "platform-internal.h"

#include <AvailabilityMacros.h>

// [[ Tiger ]] NSSoundDelegate was formalised in 10.6; on 10.4 the methods are
//   an informal category so an empty protocol decl gives identical behaviour.
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_6
@protocol NSSoundDelegate @end
#endif

#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_5
// [[ Tiger ]] NSSound on 10.4 has no volume or looping control; QTMovie
//   (weak-linked QTKit, as per the QT player) exposes both, so sounds are
//   played through an invisible QTMovie on Tiger.
#include <QTKit/QTKit.h>

extern bool MCQTInit(void);
extern "C" int initialise_weak_link_QTKit(void);
extern "C" void *QTMovieDidEndNotification_ptr;
extern "C" void *QTMovieLoopsAttribute_ptr;
#endif

////////////////////////////////////////////////////////////////////////////////

@interface com_runrev_livecode_MCSoundDelegate: NSObject<NSSoundDelegate>

- (void)sound: (NSSound *)sound didFinishPlaying:(BOOL)finishedPlaying;

@end

@implementation com_runrev_livecode_MCSoundDelegate

- (void)sound:(NSSound *)sound didFinishPlaying:(BOOL)finishedPlaying
{
    MCPlatformCallbackSendSoundFinished((MCPlatformSoundRef)sound);
}

#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_5
- (void)movieDidEnd:(NSNotification *)notification
{
    MCPlatformCallbackSendSoundFinished((MCPlatformSoundRef)[notification object]);
}
#endif

@end

static com_runrev_livecode_MCSoundDelegate *s_delegate = nil;

////////////////////////////////////////////////////////////////////////////////

void MCPlatformSoundCreateWithData(const void *p_data, size_t p_data_size, MCPlatformSoundRef& r_sound)
{
    NSData *t_data;
    t_data = [NSData dataWithBytes: p_data length: p_data_size];

    if (s_delegate == nil)
        s_delegate = [[com_runrev_livecode_MCSoundDelegate alloc] init];

#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_5
    r_sound = nil;
    if (!MCQTInit())
        return;

    Class t_movie_class;
    t_movie_class = NSClassFromString(@"QTMovie");
    if (t_movie_class == nil)
        return;

    NSError *t_error;
    t_error = nil;
    QTMovie *t_movie;
    t_movie = [[t_movie_class alloc] initWithData: t_data error: &t_error];
    if (t_movie == nil)
        return;

    NSString *t_end_notification;
    t_end_notification = *(NSString **)QTMovieDidEndNotification_ptr;
    if (t_end_notification != nil)
        [[NSNotificationCenter defaultCenter] addObserver: s_delegate
                                                 selector: @selector(movieDidEnd:)
                                                     name: t_end_notification
                                                   object: t_movie];

    r_sound = (MCPlatformSoundRef)t_movie;
#else
    NSSound *t_sound;
    t_sound = [[NSSound alloc] initWithData: t_data];

    [t_sound setDelegate: s_delegate];

    r_sound = (MCPlatformSoundRef)t_sound;
#endif
}

void MCPlatformSoundRetain(MCPlatformSoundRef self)
{
    NSSound *t_sound;
    t_sound = (NSSound *)self;
    [t_sound retain];
}

void MCPlatformSoundRelease(MCPlatformSoundRef self)
{
    NSSound *t_sound;
    t_sound = (NSSound *)self;
    [t_sound release];
}

bool MCPlatformSoundIsPlaying(MCPlatformSoundRef self)
{
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_5
    QTMovie *t_movie;
    t_movie = (QTMovie *)self;
    return [t_movie rate] != 0.0f;
#else
    NSSound *t_sound;
    t_sound = (NSSound *)self;
    return [t_sound isPlaying];
#endif
}

void MCPlatformSoundPlay(MCPlatformSoundRef self)
{
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_5
    [(QTMovie *)self play];
#else
    [(NSSound *)self play];
#endif
}

void MCPlatformSoundPause(MCPlatformSoundRef self)
{
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_5
    // [[ Tiger ]] QTMovie stop pauses playback retaining the current time.
    [(QTMovie *)self stop];
#else
    [(NSSound *)self pause];
#endif
}

void MCPlatformSoundResume(MCPlatformSoundRef self)
{
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_5
    [(QTMovie *)self play];
#else
    [(NSSound *)self resume];
#endif
}

void MCPlatformSoundStop(MCPlatformSoundRef self)
{
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_5
    // [[ Tiger ]] NSSound stop resets the playhead to the start; QTMovie stop
    //   only pauses, so reset the current time to match.
    [(QTMovie *)self stop];
    QTTime t_zero;
    t_zero.timeValue = 0;
    t_zero.timeScale = 1;
    t_zero.flags = 0;
    [(QTMovie *)self setCurrentTime: t_zero];
#else
    [(NSSound *)self stop];
#endif
}

void MCPlatformSoundSetProperty(MCPlatformSoundRef self, MCPlatformSoundProperty property, MCPlatformPropertyType type, void *value)
{
    NSSound *t_sound;
    t_sound = (NSSound *)self;
    
    switch(property)
    {
        case kMCPlatformSoundPropertyVolume:
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_5
            [(QTMovie *)self setVolume: (float)*(double *)value];
#else
            [t_sound setVolume: *(double *)value];
#endif
            break;
        case kMCPlatformSoundPropertyLooping:
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_5
            if (QTMovieLoopsAttribute_ptr != NULL)
                [(QTMovie *)self setAttribute: [NSNumber numberWithBool: *(bool *)value]
                                      forKey: *(NSString **)QTMovieLoopsAttribute_ptr];
#else
            [t_sound setLoops: *(bool *)value];
#endif
            break;
            
        default:
            assert(false);
            break;
    }
}

void MCPlatformSoundGetProperty(MCPlatformSoundRef self, MCPlatformSoundProperty property, MCPlatformPropertyType type, void *value)
{
    NSSound *t_sound;
    t_sound = (NSSound *)self;
}

////////////////////////////////////////////////////////////////////////////////

#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_6
// [[ Tiger ]] The AudioObject/AudioHardwareService API is 10.6+; on 10.4 the
//   classic AudioHardware/AudioDevice property calls provide the same
//   functionality. There is no "virtual master volume" property on 10.4 - the
//   master channel volume scalar is used instead.
static AudioDeviceID get_default_audio_device_id(void)
{
    AudioDeviceID t_id;
    UInt32 t_size;
    t_id = kAudioDeviceUnknown;
    t_size = sizeof(t_id);
    AudioHardwareGetProperty(kAudioHardwarePropertyDefaultOutputDevice, &t_size, &t_id);
    return t_id;
}

static bool get_device_mute(AudioDeviceID p_device, bool& r_mute)
{
    UInt32 t_mute;
    UInt32 t_size;
    t_mute = 0;
    t_size = sizeof(t_mute);
    if (AudioDeviceGetProperty(p_device, 0, false, kAudioDevicePropertyMute, &t_size, &t_mute) != noErr)
        return false;
    r_mute = (t_mute == 1);
    return true;
}

void MCMacPlatformGetGlobalVolume(double& r_volume)
{
    AudioDeviceID t_device_id;
    t_device_id = get_default_audio_device_id();

    Float32 t_volume;
    UInt32 t_size;
    t_volume = 1.0f;
    t_size = sizeof(t_volume);

    // AL-2014-08-12: [[ Bug 13160 ]] If the system audio is muted, return 0
    bool t_mute;
    if (t_device_id == kAudioDeviceUnknown ||
        AudioDeviceGetProperty(t_device_id, 0, false,
                               kAudioDevicePropertyVolumeScalar, &t_size, &t_volume) != noErr ||
        !get_device_mute(t_device_id, t_mute))
    {
        r_volume = 1.0;
        return;
    }

    r_volume = t_mute ? 0 : fmin(fmax(t_volume, 0.0), 1.0);
}

static bool set_device_mute(AudioDeviceID p_device, bool p_mute)
{
    UInt32 t_size;
    Boolean t_can_set;
    t_size = 0;
    t_can_set = false;
    if (AudioDeviceGetPropertyInfo(p_device, 0, false, kAudioDevicePropertyMute, &t_size, &t_can_set) != noErr ||
        !t_can_set)
        return false;

    UInt32 t_mute;
    t_mute = p_mute ? 1 : 0;
    if (AudioDeviceSetProperty(p_device, NULL, 0, false, kAudioDevicePropertyMute, sizeof(t_mute), &t_mute) != noErr)
        return false;

    return true;
}

static bool set_device_volume(AudioDeviceID p_device, double p_volume)
{
    UInt32 t_size;
    Boolean t_can_set;
    t_size = 0;
    t_can_set = false;
    if (AudioDeviceGetPropertyInfo(p_device, 0, false,
                                   kAudioDevicePropertyVolumeScalar, &t_size, &t_can_set) != noErr ||
        !t_can_set)
        return false;

    Float32 t_volume;
    t_volume = p_volume;
    if (AudioDeviceSetProperty(p_device, NULL, 0, false,
                               kAudioDevicePropertyVolumeScalar, sizeof(t_volume), &t_volume) != noErr)
        return false;

    return true;
}

void MCMacPlatformSetGlobalVolume(double p_volume)
{
    p_volume = fmin(fmax(p_volume, 0.0), 1.0);

    AudioDeviceID t_device_id;
    t_device_id = get_default_audio_device_id();
    if (t_device_id == kAudioDeviceUnknown)
        return;

    set_device_volume(t_device_id, p_volume);
    set_device_mute(t_device_id, p_volume < 0.001);
}

#else /* MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_6 */

static AudioDeviceID get_default_audio_device_id(void)
{
    AudioObjectPropertyAddress t_addr;
    t_addr . mElement = kAudioObjectPropertyElementMaster;
    t_addr . mSelector = kAudioHardwarePropertyDefaultOutputDevice;
    t_addr . mScope = kAudioObjectPropertyScopeGlobal;

    AudioDeviceID t_id;
    UInt32 t_prop_size;
    t_id = kAudioObjectUnknown;
    t_prop_size = sizeof(AudioDeviceID);
    if (AudioHardwareServiceHasProperty(kAudioObjectSystemObject, &t_addr))
        AudioHardwareServiceGetPropertyData(kAudioObjectSystemObject, &t_addr, 0, NULL, &t_prop_size, &t_id);
    
    return t_id;
}

static bool get_device_mute(AudioDeviceID p_device, bool& r_mute)
{
    AudioObjectPropertyAddress t_addr;
    t_addr . mElement = kAudioObjectPropertyElementMaster;
    t_addr . mScope = kAudioDevicePropertyScopeOutput;
    t_addr . mSelector = kAudioDevicePropertyMute;
    if (!AudioHardwareServiceHasProperty(p_device, &t_addr))
        return false;
    
    UInt32 t_prop_size;
    UInt32 t_mute;
    t_prop_size = sizeof(UInt32);
    if (AudioHardwareServiceGetPropertyData(p_device, &t_addr, 0, NULL, &t_prop_size, &t_mute) != noErr)
        return false;
    
    r_mute = (t_mute == 1);
    return true;
}

void MCMacPlatformGetGlobalVolume(double& r_volume)
{
    AudioObjectPropertyAddress t_addr;
    t_addr . mElement = kAudioObjectPropertyElementMaster;
    t_addr . mSelector = kAudioHardwareServiceDeviceProperty_VirtualMasterVolume;
    t_addr . mScope = kAudioDevicePropertyScopeOutput;
    
    AudioDeviceID t_device_id;
    t_device_id = get_default_audio_device_id();
    
    Float32 t_volume;
    UInt32 t_prop_size;
    t_prop_size = sizeof(Float32);
    
    // AL-2014-08-12: [[ Bug 13160 ]] If the system audio is muted, return 0
    bool t_mute;
    if (t_device_id == kAudioObjectUnknown ||
        !AudioHardwareServiceHasProperty(t_device_id, &t_addr) ||
        AudioHardwareServiceGetPropertyData(t_device_id, &t_addr, 0, NULL, &t_prop_size, &t_volume) != noErr ||
        !get_device_mute(t_device_id, t_mute))
    {
        r_volume = 1.0;
        return;
    }
    
    r_volume = t_mute ? 0 : fmin(fmax(t_volume, 0.0), 1.0);
}

static bool set_device_mute(AudioDeviceID p_device, bool p_mute)
{
    AudioObjectPropertyAddress t_addr;
    t_addr . mElement = kAudioObjectPropertyElementMaster;
    t_addr . mScope = kAudioDevicePropertyScopeOutput;
    t_addr . mSelector = kAudioDevicePropertyMute;
    if (!AudioHardwareServiceHasProperty(p_device, &t_addr))
        return false;
    
    Boolean t_can_set;
    if (AudioHardwareServiceIsPropertySettable(p_device, &t_addr, &t_can_set) != noErr ||
        !t_can_set)
        return false;
    
    UInt32 t_prop_size;
    UInt32 t_mute;
    t_prop_size = sizeof(UInt32);
    t_mute = p_mute ? 1 : 0;
    if (AudioHardwareServiceSetPropertyData(p_device, &t_addr, 0, NULL, t_prop_size, &t_mute) != noErr)
        return false;
    
    return true;
}

static bool set_device_volume(AudioDeviceID p_device, double p_volume)
{
    AudioObjectPropertyAddress t_addr;
    t_addr . mElement = kAudioObjectPropertyElementMaster;
    t_addr . mScope = kAudioDevicePropertyScopeOutput;
    t_addr . mSelector = kAudioHardwareServiceDeviceProperty_VirtualMasterVolume;
    if (!AudioHardwareServiceHasProperty(p_device, &t_addr))
        return false;
    
    if (!AudioHardwareServiceHasProperty(p_device, &t_addr))
        return false;
    
    Boolean t_can_set;
    t_can_set = NO;
    if (AudioHardwareServiceIsPropertySettable(p_device, &t_addr, &t_can_set) != noErr ||
        !t_can_set)
        return false;
    
    UInt32 t_prop_size;
    Float32 t_volume;
    t_prop_size = sizeof(Float32);
    t_volume = p_volume;
    if (AudioHardwareServiceSetPropertyData(p_device, &t_addr, 0, NULL, t_prop_size, &t_volume) != noErr)
        return false;
    
    return true;
}

void MCMacPlatformSetGlobalVolume(double p_volume)
{
    p_volume = fmin(fmax(p_volume, 0.0), 1.0);
    
    AudioDeviceID t_device_id;
    t_device_id = get_default_audio_device_id();
    if (t_device_id == kAudioObjectUnknown)
        return;
    
    set_device_volume(t_device_id, p_volume);
    set_device_mute(t_device_id, p_volume < 0.001);
}

#endif /* MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_6 */

////////////////////////////////////////////////////////////////////////////////
