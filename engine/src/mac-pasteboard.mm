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

#include "globdefs.h"
#include "imagebitmap.h"

#include "platform.h"
#include "platform-internal.h"

#include "mac-internal.h"

#ifdef FEATURE_QUICKTIME
#include <QuickTime/QuickTime.h>
#endif

////////////////////////////////////////////////////////////////////////////////

extern bool MCImageBitmapToCGImage(MCImageBitmap *p_bitmap, bool p_copy, bool p_invert, CGImageRef &r_image);

////////////////////////////////////////////////////////////////////////////////

struct MCPlatformPasteboard
{
	uint32_t references;
	NSPasteboard *ns_pasteboard;
};

////////////////////////////////////////////////////////////////////////////////

#define kMCMacPasteboardObjectsUTString @"com.runrev.livecode.objects-1"
#define kMCMacPasteboardPrivateUTString @"com.runrev.livecode.private"

bool MCMacPasteboardConvertIdentity(const MCString& in_data, MCString& r_out_data);
bool MCMacPasteboardConvertTIFFToPNG(const MCString& in_data, MCString& r_out_data);
bool MCMacPasteboardConvertHTMLToRTF(const MCString& in_data, MCString& r_out_data);
bool MCMacPasteboardConvertFileURLToFiles(const MCString& in_data, MCString& r_out_data);

static struct { NSString *type; MCPlatformPasteboardFlavor flavor; bool (*converter)(const MCString& in_data, MCString& out_data); } s_flavor_mappings[] =
{
	{ (NSString *)kUTTypeUTF8PlainText, kMCPlatformPasteboardFlavorUTF8, MCMacPasteboardConvertIdentity },
	{ (NSString *)kUTTypeRTF, kMCPlatformPasteboardFlavorRTF, MCMacPasteboardConvertIdentity },
	{ (NSString *)kUTTypeHTML, kMCPlatformPasteboardFlavorRTF, MCMacPasteboardConvertHTMLToRTF },
	{ (NSString *)kUTTypeFileURL, kMCPlatformPasteboardFlavorFiles, MCMacPasteboardConvertFileURLToFiles },
	{ (NSString *)kUTTypeJPEG, kMCPlatformPasteboardFlavorJPEG, MCMacPasteboardConvertIdentity },
	{ (NSString *)kUTTypeGIF, kMCPlatformPasteboardFlavorGIF, MCMacPasteboardConvertIdentity },
	{ (NSString *)kUTTypePNG, kMCPlatformPasteboardFlavorPNG, MCMacPasteboardConvertIdentity },
	{ (NSString *)kUTTypeTIFF, kMCPlatformPasteboardFlavorPNG, MCMacPasteboardConvertTIFFToPNG },
	
	// COCOA-TODO: Declare objects UT type so copy/paste objects works between LiveCode instances.
    // PM-2014-04-29: [[Bug 12304]] Updated Revolution-Info.plist to declare objects UT type 
	{ kMCMacPasteboardObjectsUTString, kMCPlatformPasteboardFlavorObjects, MCMacPasteboardConvertIdentity },
	//{ @"com.runrev.livecode.text-styled-1", kMCPlatformPasteboardFlavorStyledText, MCMacPasteboardConvertIdentity },
};

////////////////////////////////////////////////////////////////////////////////

void MCMacPlatformPasteboardCreate(NSPasteboard *p_pasteboard, MCPlatformPasteboardRef& r_pasteboard)
{
	MCPlatformPasteboardRef t_pasteboard;
	/* UNCHECKED */ MCMemoryNew(t_pasteboard);
	
	t_pasteboard -> references = 1;
	t_pasteboard -> ns_pasteboard = p_pasteboard;
	[p_pasteboard retain];
	
	r_pasteboard = t_pasteboard;
}

void MCPlatformPasteboardRetain(MCPlatformPasteboardRef p_pasteboard)
{
	p_pasteboard -> references += 1;
}

void MCPlatformPasteboardRelease(MCPlatformPasteboardRef p_pasteboard)
{
	p_pasteboard -> references -= 1;
	if (p_pasteboard -> references == 0)
	{
		[p_pasteboard -> ns_pasteboard release];
		MCMemoryDelete(p_pasteboard);
	}
}

uindex_t MCPlatformPasteboardGetGeneration(MCPlatformPasteboardRef p_pasteboard)
{
	return [p_pasteboard -> ns_pasteboard changeCount];
}

bool MCPlatformPasteboardQuery(MCPlatformPasteboardRef p_pasteboard, MCPlatformPasteboardFlavor*& r_flavors, uindex_t& r_flavor_count)
{
	// [[ Tiger ]] The item-based NSPasteboard API is 10.6+; on 10.4 the type
	//   list of the (single-owner) pasteboard is fetched directly.
	NSArray *t_types;
	t_types = [p_pasteboard -> ns_pasteboard types];

	// Now process the types on the pasteboard.
	MCPlatformPasteboardFlavor *t_flavors;
	uindex_t t_flavor_count;
	t_flavors = nil;
	t_flavor_count = 0;
	if (t_types != nil)
	{
		// Allocate the array of flavors, this need be no longer than the number
		// of published types for the item.
		if (!MCMemoryNewArray([t_types count], t_flavors))
			return false;
		
		// Now create a list of types in order.
		for(uindex_t i = 0; i < [t_types count]; i++)
		{
			NSString *t_type;
			t_type = (NSString *)[t_types objectAtIndex: i];
			
			// Loop through the mapping list, adding any flavors which we support for
			// the UT.
			for(uindex_t j = 0; j < sizeof(s_flavor_mappings) / sizeof(s_flavor_mappings[0]); j++)
				if ([t_type isEqualTo: s_flavor_mappings[j] . type])
				{
					bool t_found;
					t_found = false;
					
					for(uindex_t k = 0; k < t_flavor_count; k++)
						if (t_flavors[k] == s_flavor_mappings[j] . flavor)
						{
							t_found = true;
							break;
						}
					
					if (!t_found)
						t_flavors[t_flavor_count++] = s_flavor_mappings[j] . flavor;
				}
		}
	}
	
	r_flavors = t_flavors;
	r_flavor_count = t_flavor_count;
	
	return true;
}

bool MCPlatformPasteboardFetch(MCPlatformPasteboardRef p_pasteboard, MCPlatformPasteboardFlavor p_flavor, void*& r_bytes, uindex_t& r_byte_count)
{
	// If we are requesting files, then handle it specially.
	if (p_flavor == kMCPlatformPasteboardFlavorFiles)
	{
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_6
		// [[ Tiger ]] readObjectsForClasses: is 10.6+; file drops are carried
		//   on NSFilenamesPboardType as a path array on 10.4.
		NSArray *t_paths;
		t_paths = [p_pasteboard -> ns_pasteboard propertyListForType: NSFilenamesPboardType];
#else
		NSArray *t_urls;
		t_urls = [p_pasteboard -> ns_pasteboard readObjectsForClasses: [NSArray arrayWithObject: [NSURL class]]
															  options: [NSDictionary dictionaryWithObject:[NSNumber numberWithBool:YES]
																								   forKey: NSPasteboardURLReadingFileURLsOnlyKey]];
#endif

		NSMutableString *t_files;
		t_files = [[NSMutableString alloc] init];
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_6
		if (t_paths != nil)
			for(uindex_t i = 0; i < [t_paths count]; i++)
				[t_files appendFormat: @"%s%@", i != 0 ? "\n" : "", (NSString *)[t_paths objectAtIndex: i]];
#else
		for(uindex_t i = 0; i < [t_urls count]; i++)
			[t_files appendFormat: @"%s%@", i != 0 ? "\n" : "", [(NSURL *)[t_urls objectAtIndex: i] path]];
#endif

		r_bytes = strdup([t_files UTF8String]);
		r_byte_count = strlen((char *)r_bytes);

		[t_files release];
	
		return true;
	}
	else
	{
		// [[ Tiger ]] The item-based NSPasteboard API is 10.6+; on 10.4 the
		//   type list is fetched from the pasteboard directly.
		NSArray *t_types;
		t_types = [p_pasteboard -> ns_pasteboard types];
		
		// Now loop through our mapping list, trying to find a format that is appropriate.
		for(uindex_t i = 0; i < [t_types count]; i++)
		{
			NSString *t_type;
			t_type = (NSString *)[t_types objectAtIndex: i];

			for(uindex_t j = 0; j < sizeof(s_flavor_mappings) / sizeof(s_flavor_mappings[0]); j++)
				if ([t_type isEqualTo: s_flavor_mappings[j] . type] &&
					p_flavor == s_flavor_mappings[j] . flavor)
				{
					NSData *t_data;
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_6
					t_data = [p_pasteboard -> ns_pasteboard dataForType: t_type];
#else
					t_data = [t_item dataForType: t_type];
#endif
					
					MCString t_in_data;
					t_in_data . set((const char *)[t_data bytes], [t_data length]);
					
					MCString t_out_data;
					if (!s_flavor_mappings[j] . converter(t_in_data, t_out_data))
						return false;
					
					r_bytes = (void *)t_out_data . getstring();
					r_byte_count = t_out_data . getlength();
					
					return true;
				}
		}
	}
	
	return false;
}

//////////

@interface com_runrev_livecode_MCPasteboardProvider: NSObject<
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_6
// [[ Tiger ]] NSPasteboardItemDataProvider is 10.6+; on 10.4 lazy data
//   provisioning goes through the informal pasteboard owner protocol.
	NSObject
#else
	NSPasteboardItemDataProvider
#endif
>
{
	MCPlatformPasteboardRef m_pasteboard;
	void *m_handle;
}

- (id)initWithPasteboard:(MCPlatformPasteboardRef)pasteboard handle:(void *)handle;
- (void)dealloc;

#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_6
- (void)pasteboard:(NSPasteboard *)pasteboard provideDataForType:(NSString *)type;
- (void)pasteboardChangedOwner:(NSPasteboard *)pasteboard;
#else
- (void)pasteboard:(NSPasteboard *)pasteboard item:(NSPasteboardItem *)item provideDataForType:(NSString *)type;
- (void)pasteboardFinishedWithDataProvider:(NSPasteboard *)pasteboard;
#endif

@end

@implementation com_runrev_livecode_MCPasteboardProvider

- (id)initWithPasteboard:(MCPlatformPasteboardRef)pasteboard handle:(void *)handle
{
	self = [super init];
	if (self == nil)
		return nil;
		
	m_pasteboard = pasteboard;
	m_handle = handle;
	
	return self;
}

- (void)dealloc
{
	[super dealloc];
}

- (void)MCProvideDataToPasteboard:(NSPasteboard *)pasteboard item:(id)item type:(NSString *)type
{
	MCPlatformPasteboardFlavor t_flavor;
	if ([type isEqualTo: (NSString *)kUTTypeUTF8PlainText])
		t_flavor = kMCPlatformPasteboardFlavorUTF8;
	else if ([type isEqualTo: (NSString *)kUTTypeRTF])
		t_flavor = kMCPlatformPasteboardFlavorRTF;
	else if ([type isEqualTo: (NSString *)kUTTypeHTML])
		t_flavor = kMCPlatformPasteboardFlavorHTML;
	else if ([type isEqualTo: (NSString *)kUTTypeFileURL])
		t_flavor = kMCPlatformPasteboardFlavorFiles;
	else if ([type isEqualTo: (NSString *)kUTTypeJPEG])
		t_flavor = kMCPlatformPasteboardFlavorJPEG;
	else if ([type isEqualTo: (NSString *)kUTTypeGIF])
		t_flavor = kMCPlatformPasteboardFlavorGIF;
	else if ([type isEqualTo: (NSString *)kUTTypePNG])
		t_flavor = kMCPlatformPasteboardFlavorPNG;
	else if ([type isEqualTo: kMCMacPasteboardObjectsUTString])
		t_flavor = kMCPlatformPasteboardFlavorObjects;
	else
	{
		NSLog(@"Unknown pboard type %@", type);
		return;
	}

	void *t_data;
	size_t t_data_size;
	MCPlatformCallbackSendPasteboardResolve(m_pasteboard, t_flavor, m_handle, t_data, t_data_size);

	if (t_data != nil)
	{
		NSData *t_ns_data;
		t_ns_data = [[NSData alloc] initWithBytes: t_data length: t_data_size];
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_6
		[pasteboard setData: t_ns_data forType: type];
#else
		[item setData: t_ns_data forType: type];
#endif
		[t_ns_data release];

		MCMemoryDeallocate(t_data);
	}
}

#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_6
- (void)pasteboard:(NSPasteboard *)pasteboard provideDataForType:(NSString *)type
{
	[self MCProvideDataToPasteboard: pasteboard item: nil type: type];
}

- (void)pasteboardChangedOwner:(NSPasteboard *)pasteboard
{
}
#else
- (void)pasteboard:(NSPasteboard *)pasteboard item:(NSPasteboardItem *)item provideDataForType:(NSString *)type
{
	[self MCProvideDataToPasteboard: pasteboard item: item type: type];
}

- (void)pasteboardFinishedWithDataProvider:(NSPasteboard *)pasteboard
{
}
#endif

@end

void MCPlatformPasteboardClear(MCPlatformPasteboardRef p_pasteboard)
{
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_6
	// [[ Tiger ]] clearContents is 10.6+; declaring no types empties the pboard.
	[p_pasteboard -> ns_pasteboard declareTypes: [NSArray array] owner: nil];
#else
	[p_pasteboard -> ns_pasteboard clearContents];
#endif
}

bool MCPlatformPasteboardStore(MCPlatformPasteboardRef p_pasteboard, MCPlatformPasteboardFlavor *p_flavors, uindex_t p_flavor_count, void *p_handle)
{
	// We handle files specially.
	if (p_flavor_count > 0 && p_flavors[0] == kMCPlatformPasteboardFlavorFiles)
	{
		void *t_data;
		size_t t_data_size;
		MCPlatformCallbackSendPasteboardResolve(p_pasteboard, kMCPlatformPasteboardFlavorFiles, p_handle, t_data, t_data_size);
		
		NSString *t_string;
		t_string = [[NSString alloc] initWithBytes: t_data length: t_data_size encoding: NSUTF8StringEncoding];
		
		NSArray *t_files;
		t_files = [t_string componentsSeparatedByString: @"\n"];
		
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_6
		// [[ Tiger ]] writeObjects: is 10.6+; file lists are stored on
		//   NSFilenamesPboardType as a path property list on 10.4.
		[p_pasteboard -> ns_pasteboard declareTypes: [NSArray arrayWithObject: NSFilenamesPboardType] owner: nil];
		[p_pasteboard -> ns_pasteboard setPropertyList: t_files forType: NSFilenamesPboardType];
#else
		NSMutableArray *t_urls;
		t_urls = [[NSMutableArray alloc] init];
		for(uindex_t i = 0; i < [t_files count]; i++)
		{
			NSURL *t_url;
			t_url = [[NSURL alloc] initFileURLWithPath: (NSString *)[t_files objectAtIndex: i]];
			if (t_url != nil)
				[t_urls addObject: t_url];
			[t_url release];
		}

		[p_pasteboard -> ns_pasteboard writeObjects: t_urls];
		[t_urls release];
#endif

		[t_string release];
	}
	else
	{
#if MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_6
		NSPasteboardItem *t_item;
		t_item = [[NSPasteboardItem alloc] init];
#endif

		com_runrev_livecode_MCPasteboardProvider *t_provider;
		t_provider = [[com_runrev_livecode_MCPasteboardProvider alloc] initWithPasteboard: p_pasteboard handle: p_handle];
		
		NSMutableArray *t_flavor_strings;
		t_flavor_strings = [[NSMutableArray alloc] init];
		for(uindex_t i = 0; i < p_flavor_count; i++)
		{
			NSString *t_flavor_string;
			switch(p_flavors[i])
			{
				case kMCPlatformPasteboardFlavorUTF8:
					t_flavor_string = (NSString *)kUTTypeUTF8PlainText;
					break;
				case kMCPlatformPasteboardFlavorRTF:
					t_flavor_string = (NSString *)kUTTypeRTF;
					break;
				case kMCPlatformPasteboardFlavorHTML:
					t_flavor_string = (NSString *)kUTTypeHTML;
					break;
				case kMCPlatformPasteboardFlavorPNG:
					t_flavor_string = (NSString *)kUTTypePNG;
					break;
				case kMCPlatformPasteboardFlavorJPEG:
					t_flavor_string = (NSString *)kUTTypeJPEG;
					break;
				case kMCPlatformPasteboardFlavorGIF:
					t_flavor_string = (NSString *)kUTTypeGIF;
					break;
				case kMCPlatformPasteboardFlavorObjects:
					t_flavor_string = kMCMacPasteboardObjectsUTString;
					break;
	//			case kMCPlatformPasteboardFlavorStyledText:
	//				t_flavor_string = @"";
	//				break;
                default:
                    MCUnreachableReturn(false);
			}
			[t_flavor_strings addObject: t_flavor_string];
		}
			
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_6
		// [[ Tiger ]] declareTypes:owner: retains the owner, which lazily
		//   provides data via pasteboard:provideDataForType:.
		[p_pasteboard -> ns_pasteboard declareTypes: t_flavor_strings owner: t_provider];
#else
		[t_item setDataProvider: t_provider forTypes: t_flavor_strings];
#endif
		[t_flavor_strings release];

#if MAC_OS_X_VERSION_MAX_ALLOWED >= MAC_OS_X_VERSION_10_6
		[p_pasteboard -> ns_pasteboard writeObjects: [NSArray arrayWithObject: t_item]];
#endif
	}
	
	return true;
}

////////////////////////////////////////////////////////////////////////////////

void MCPlatformGetClipboard(MCPlatformPasteboardRef& r_pasteboard)
{
	MCMacPlatformPasteboardCreate([NSPasteboard generalPasteboard], r_pasteboard);
}

////////////////////////////////////////////////////////////////////////////////

void MCPlatformGetDragboard(MCPlatformPasteboardRef& r_dragboard)
{
	MCMacPlatformPasteboardCreate([NSPasteboard pasteboardWithName: NSDragPboard], r_dragboard);
}

void MCPlatformDoDragDrop(MCPlatformWindowRef p_window, MCPlatformAllowedDragOperations p_allowed_operations, MCImageBitmap *p_image, const MCPoint *p_image_loc, MCPlatformDragOperation& r_operation)
{
	CGImageRef t_cg_image;
	t_cg_image = nil;
	if (p_image != nil &&
		!MCImageBitmapToCGImage(p_image, true, false, t_cg_image))
	{
		r_operation = kMCPlatformDragOperationNone;
		return;
	}
	
	if (t_cg_image == nil)
	{
		uint32_t t_pixel;
		t_pixel = 0;
		
		MCImageBitmap t_bitmap;
		t_bitmap . width = 1;
		t_bitmap . height = 1;
		t_bitmap . stride = 4;
		t_bitmap . data = &t_pixel;
		
		if (!MCImageBitmapToCGImage(&t_bitmap, true, false, t_cg_image))
		{
			r_operation = kMCPlatformDragOperationNone;
			return;
		}
	}
	
	NSImage *t_image;
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_6
	// [[ Tiger ]] NSImage initWithCGImage: and CGDataProviderCopyData are
	//   10.6+/10.5+. On 10.4 the CGImage is drawn into a bitmap context and
	//   the pixels handed to an NSBitmapImageRep.
	{
		size_t t_w, t_h, t_stride;
		t_w = CGImageGetWidth(t_cg_image);
		t_h = CGImageGetHeight(t_cg_image);
		t_stride = t_w * 4;

		CGColorSpaceRef t_cs;
		t_cs = CGColorSpaceCreateDeviceRGB();
		CGContextRef t_ctx;
		void *t_px;
		// [[ Tiger ]] On 10.4 a NULL-data context exposes no backing store -
		//   allocate it explicitly.
		t_px = malloc(t_stride * t_h);
		t_ctx = t_px != NULL ? CGBitmapContextCreate(t_px, t_w, t_h, 8, t_stride, t_cs,
			kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Host) : nil;
		CGColorSpaceRelease(t_cs);

		if (t_ctx != nil)
		{
			CGContextDrawImage(t_ctx, CGRectMake(0, 0, t_w, t_h), t_cg_image);

			NSBitmapImageRep *t_rep;
			t_rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes: NULL
														  pixelsWide: t_w
														  pixelsHigh: t_h
													   bitsPerSample: 8
													 samplesPerPixel: 4
															hasAlpha: YES
															isPlanar: NO
													  colorSpaceName: NSCalibratedRGBColorSpace
														 bytesPerRow: t_stride
														bitsPerPixel: 32];
			if (t_rep != nil)
			{
				memcpy([t_rep bitmapData], CGBitmapContextGetData(t_ctx), t_stride * t_h);
				t_image = [[NSImage alloc] init];
				[t_image addRepresentation: t_rep];
				[t_rep release];
			}
			else
				t_image = nil;
			CGContextRelease(t_ctx);
		free(t_px);
		}
		else
			t_image = nil;
	}
#else
	t_image = [[NSImage alloc] initWithCGImage: t_cg_image size: NSZeroSize];
#endif
	CGImageRelease(t_cg_image);
	
	NSSize t_image_loc;
	t_image_loc . width = t_image_loc . height = 0.0f;
	if (p_image_loc != nil)
	{
        // MW-2014-04-22: [[ Bug 12253 ]] Horizontal image offset obviously goes the other way.
		t_image_loc . width = -p_image_loc -> x;
		t_image_loc . height = p_image_loc -> y;
	}
		
	NSDragOperation t_allowed_operations;
	t_allowed_operations = 0;
	if ((p_allowed_operations & kMCPlatformDragOperationCopy) != 0)
		t_allowed_operations |= NSDragOperationCopy;
	if ((p_allowed_operations & kMCPlatformDragOperationMove) != 0)
		t_allowed_operations |= NSDragOperationMove;
	if ((p_allowed_operations & kMCPlatformDragOperationLink) != 0)
		t_allowed_operations |= NSDragOperationLink;
	
	MCMacPlatformSyncMouseBeforeDragging();
	
	// MW-2014-06-10: [[ Bug 12388 ]] If the main pboard is empty, then create a private
    //   one and put the empty string as our private UTType. (we store the actual private
    //   data locally elsewhere).
    NSPasteboard *t_pboard;
    bool t_is_private;
    t_is_private = false;
    t_pboard = [NSPasteboard pasteboardWithName: NSDragPboard];
#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_6
    if ([[t_pboard types] count] == 0)
#else
    if ([[t_pboard pasteboardItems] count] == 0)
#endif
    {
        t_is_private = true;
        t_pboard = [NSPasteboard pasteboardWithUniqueName];

#if MAC_OS_X_VERSION_MAX_ALLOWED < MAC_OS_X_VERSION_10_6
        [t_pboard declareTypes: [NSArray arrayWithObject: kMCMacPasteboardPrivateUTString] owner: nil];
        [t_pboard setString: @"" forType: kMCMacPasteboardPrivateUTString];
#else
        NSPasteboardItem *t_item;
        t_item = [[[NSPasteboardItem alloc] init] autorelease];
        [t_item setString: @"" forType: kMCMacPasteboardPrivateUTString];

        [t_pboard clearContents];
        [t_pboard writeObjects: [NSArray arrayWithObject: t_item]];
#endif
    }
    
	NSDragOperation t_op;
	t_op = [((MCMacPlatformWindow *)p_window) -> GetView() dragImage: t_image offset: t_image_loc allowing: t_allowed_operations pasteboard: t_pboard];
	
    if (t_is_private)
        [t_pboard releaseGlobally];
    
	[t_image release];
	
	//MCMacPlatformSyncMouseAfterTracking();
	
	r_operation = MCMacPlatformMapNSDragOperationToDragOperation(t_op);
}

////////////////////////////////////////////////////////////////////////////////

bool MCMacPasteboardConvertIdentity(const MCString& p_in_data, MCString& r_out_data)
{
	r_out_data . set((const char *)memdup(p_in_data . getstring(), p_in_data . getlength()), p_in_data . getlength());
	return true;
}

bool MCMacPasteboardConvertHTMLToRTF(const MCString& p_in_data, MCString& r_out_data)
{
	// SN-2013-07-26: [[ Bug 10893 ]] Convert HTML to RTF using Apple's internal class
    NSData *t_html_data;
    t_html_data = [[NSData alloc] initWithBytes: p_in_data . getstring() length: p_in_data . getlength()];
    
    NSAttributedString *t_html_string;
    t_html_string = [[NSAttributedString alloc] initWithHTML: t_html_data documentAttributes: nil];
    
    NSData *t_rtf_data;
    t_rtf_data = [t_html_string RTFFromRange: NSMakeRange(0, [t_html_string length]) documentAttributes: nil];
	
    [t_html_string release];
    [t_html_data release];
	
	r_out_data . set((const char *)memdup([t_rtf_data bytes], [t_rtf_data length]), [t_rtf_data length]);
	
	return true;
}

bool MCMacPasteboardConvertTIFFToPNG(const MCString& p_in_data, MCString& r_out_data)
{
	// MW-2010-11-17: [[ Bug 9183 ]] Check the data is actually TIFF, it is actually a PNG then
	//   do nothing (some versions of SnagIt! put PNG data masquerading as TIFF).
	if (p_in_data . getlength() >= 4 && memcmp(p_in_data . getstring(), "\211PNG", 4) == 0)
		return MCMacPasteboardConvertIdentity(p_in_data, r_out_data);

	NSAutoreleasePool *t_pool;
	t_pool = [[NSAutoreleasePool alloc] init];
	
	// Now we know it isn't PNG data, do the conversion!
	NSData *t_data;
	t_data = [[NSData alloc] initWithBytesNoCopy: (void *)p_in_data . getstring() length: p_in_data . getlength() freeWhenDone: NO];
	
	NSBitmapImageRep *t_rep;
	t_rep =[[NSBitmapImageRep alloc] initWithData: t_data];
	[t_data release];
	
	NSData *t_out_data;
	t_out_data = [t_rep representationUsingType: NSPNGFileType properties: nil];

	r_out_data . set((const char *)memdup([t_out_data bytes], [t_out_data length]), [t_out_data length]);
	
	[t_pool release];
	
	return true;
	
#ifdef QUICKTIME
	bool t_success;
	t_success = true;
	
	GraphicsImportComponent t_importer;
	t_importer = 0;
	if (t_success)
	{
		if (OpenADefaultComponent(GraphicsImporterComponentType, kQTFileTypeTIFF, &t_importer) != noErr)
			t_success = false;
	}
	
	GraphicsExportComponent t_exporter;
	t_exporter = 0;
	if (t_success)
	{
		if (OpenADefaultComponent(GraphicsExporterComponentType, kQTFileTypePNG, &t_exporter) != noErr)
			t_success = false;
	}
	
	Handle t_input_dataref_handle;
	t_input_dataref_handle = NULL;
	if (t_success)
	{
		PointerDataRefRecord t_dataref;
		t_dataref . data = (void *)p_in_data . getstring();
		t_dataref . dataLength = p_in_data . getlength();
		if (PtrToHand(&t_dataref, &t_input_dataref_handle, sizeof(PointerDataRefRecord)) != noErr)
			t_success = false;
	}
	
	if (t_success)
	{
		if (GraphicsImportSetDataReference(t_importer, t_input_dataref_handle, 'ptr ') != noErr)
			t_success = false;
	}
	
	Handle t_output_handle;
	t_output_handle = NULL;
	if (t_success)
	{
		t_output_handle = NewHandle(0);
		if (t_output_handle == NULL)
			t_success = false;
	}
	
	if (t_success)
	{
		if (GraphicsExportSetInputGraphicsImporter(t_exporter, t_importer) != noErr)
			t_success = false;
	}
	
	if (t_success)
	{
		if (GraphicsExportSetOutputHandle(t_exporter, t_output_handle) != noErr)
			t_success = false;
	}
	
	if (t_success)
	{
		if (GraphicsExportDoExport(t_exporter, NULL) != noErr)
			t_success = false;
	}
	
	MCSharedString *t_result;
	t_result = NULL;
	if (t_success)
	{
		HLock(t_output_handle);
		r_out_data . set((const char *)memdup(*t_output_handle, GetHandleSize(t_output_handle)), GetHandleSize(t_output_handle));
		HUnlock(t_output_handle);
	}
	
	if (t_output_handle != NULL)
		DisposeHandle(t_output_handle);
	
	if (t_input_dataref_handle != NULL)
		DisposeHandle(t_input_dataref_handle);
	
	if (t_exporter != 0)
		CloseComponent(t_exporter);
	
	if (t_importer != 0)
		CloseComponent(t_importer);
	
	return t_result;
#endif
}

bool MCMacPasteboardConvertFileURLToFiles(const MCString& p_in_data, MCString& r_out_data)
{
	return MCMacPasteboardConvertIdentity(p_in_data, r_out_data);
}

////////////////////////////////////////////////////////////////////////////////

NSDragOperation MCMacPlatformMapDragOperationToNSDragOperation(MCPlatformDragOperation p_operation)
{
	switch(p_operation)
	{
		case kMCPlatformDragOperationNone:
			return NSDragOperationNone;
		case kMCPlatformDragOperationCopy:
			return NSDragOperationCopy;
		case kMCPlatformDragOperationMove:
			return NSDragOperationMove;
		case kMCPlatformDragOperationLink:
			return NSDragOperationLink;
		default:
			assert(false);
			break;
	}
	
	return NSDragOperationNone;
}

MCPlatformDragOperation MCMacPlatformMapNSDragOperationToDragOperation(NSDragOperation p_operation)
{
	switch(p_operation)
	{
		case NSDragOperationNone:
			return kMCPlatformDragOperationNone;
		case NSDragOperationCopy:
			return kMCPlatformDragOperationCopy;
		case NSDragOperationMove:
			return kMCPlatformDragOperationMove;
		case NSDragOperationLink:
			return kMCPlatformDragOperationLink;
		default:
			assert(false);
			break;
	}
	
	return kMCPlatformDragOperationNone;
}

////////////////////////////////////////////////////////////////////////////////
