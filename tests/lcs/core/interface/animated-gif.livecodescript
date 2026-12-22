script "CoreInterfaceAnimatedGif"
/*
Copyright (C) 2026 the OXTB7 contributors.

This file is part of OXTB7.

OXTB7 is free software; you can redistribute it and/or modify it under
the terms of the GNU General Public License v3 as published by the Free
Software Foundation.

OXTB7 is distributed in the hope that it will be useful, but WITHOUT ANY
WARRANTY; without even the implied warranty of MERCHANTABILITY or
FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License
for more details.

You should have received a copy of the GNU General Public License
along with OXTB7.  If not see <http://www.gnu.org/licenses/>.  */

-- Animated GIFs: how their frames are put together (igif.cpp), carried
-- over from OXT-Beyond with its tests.
--
-- The GIFs are a few pixels each. Palette: red, green, blue, black. A pixel
-- reads as "red,green,blue,alpha".

constant kGifHoles = "R0lGODlhAgABAIEAAP8AAAD/AAAA/wAAACH/C05FVFNDQVBFMi4wAwEAAAAh+QQACgAAACwAAAAAAgABAAACAoQKACH5BAEAAAMALAAAAAACAAEAAAICXAoAIfkEABkAAAAsAAAAAAIAAQAAAgJMCgA7"
constant kGifRestorePrevious = "R0lGODlhAQADAIEAAP8AAAD/AAAA/wAAACH/C05FVFNDQVBFMi4wAwEAAAAh+QQEBQAAACwAAAAAAQADAAACAoQLACH5BAwFAAAALAAAAQABAAIAAAICTAoAIfkEBAUAAAAsAAAAAAEAAQAAAgJUAQA7"
constant kGifPastCanvas = "R0lGODlhAgABAIEAAP8AAAD/AAAA/wAAACH/C05FVFNDQVBFMi4wAwEAAAAh+QQEBQAAACwAAAAAAgABAAACAgQKACH5BAQFAAAALAEAAAACAAEAAAICjAoAOw=="

constant kGifFirstFrameClear = "R0lGODlhAwABAIEAAP8AAAD/AAAA/wAAACH/C05FVFNDQVBFMi4wAwEAAAAh+QQFBQADACwAAAAAAgABAAACAhwKACH5BAQFAAAALAAAAAADAAEAAAICjAsAOw=="
local sStack

private command _MakeImage pGif
   create invisible stack "AnimatedGifTest"
   put the short name of it into sStack
   set the defaultStack to sStack
   create image "G"
   set the text of image "G" to base64Decode(pGif)
   set the width of image "G" to the formattedWidth of image "G"
   set the height of image "G" to the formattedHeight of image "G"
end _MakeImage

private command _DeleteStack
   if sStack is not empty and there is a stack sStack then
      delete stack sStack
   end if
   put empty into sStack
end _DeleteStack

-- The pixels of frame pFrame of image "G", one a line
private function _Frame pFrame
   local tData, tAlpha, tOut
   set the currentFrame of image "G" to pFrame
   put the imageData of image "G" into tData
   put the alphaData of image "G" into tAlpha
   repeat with i = 0 to (the number of bytes of tAlpha) - 1
      put byteToNum(byte i * 4 + 2 of tData) & comma & \
            byteToNum(byte i * 4 + 3 of tData) & comma & \
            byteToNum(byte i * 4 + 4 of tData) & comma & \
            byteToNum(byte i + 1 of tAlpha) & return after tOut
   end repeat
   delete the last char of tOut
   return tOut
end _Frame

-------------------------------------------------------------------------------
-- How the frames are put together

on TestTransparentPixelsKeepWhatIsUnder
   -- No disposal given (what most GIF makers write): frame 2's transparent
   -- first pixel leaves frame 1's red there, as every browser shows it.
   -- In 7.4.5 and before it punched a clear hole ("0,0,0,0").
   _MakeImage kGifHoles
   TestAssert "three frames", the frameCount of image "G" is 3
   TestAssert "frame 1", _Frame(1) is "255,0,0,255" & return & "0,0,255,255"
   TestAssert "frame 2 keeps frame 1's red under its transparent pixel", \
         _Frame(2) is "255,0,0,255" & return & "0,255,0,255"
   TestAssert "frame 3", _Frame(3) is "0,255,0,255" & return & "0,255,0,255"
   _DeleteStack
end TestTransparentPixelsKeepWhatIsUnder

on TestRestoreToPreviousOnATallCanvas
   -- Frame 2 (the lower two rows) is "restore to previous": frame 3 finds
   -- them red again. In 7.4.5 and before the restore compared a height with a
   -- width and was skipped on a canvas taller than wide.
   _MakeImage kGifRestorePrevious
   TestAssert "frame 2 draws the lower rows", \
         _Frame(2) is "255,0,0,255" & return & "0,255,0,255" & return & "0,255,0,255"
   TestAssert "frame 3 finds them restored", \
         _Frame(3) is "0,0,255,255" & return & "255,0,0,255" & return & "255,0,0,255"
   _DeleteStack
end TestRestoreToPreviousOnATallCanvas

on TestFramePastTheCanvasIsClipped
   -- Frame 2 reaches one pixel past the canvas: the pixel on it is drawn.
   -- In 7.4.5 and before such a frame was not drawn at all.
   _MakeImage kGifPastCanvas
   TestAssert "frame 2's pixel on the canvas", \
         _Frame(2) is "255,0,0,255" & return & "0,255,0,255"
   _DeleteStack
end TestFramePastTheCanvasIsClipped

on TestTheCanvasStartsClear
   -- The first frame covers two of three pixels, the first of them its
   -- transparent colour: both of the pixels it leaves are clear, not
   -- whatever was in the memory the canvas was made in.
   _MakeImage kGifFirstFrameClear
   TestAssert "frame 1", _Frame(1) is "0,0,0,0" & return & "255,0,0,255" & return & "0,0,0,0"
   TestAssert "frame 2", _Frame(2) is "0,255,0,255" & return & "0,255,0,255" & return & "0,255,0,255"
   _DeleteStack
end TestTheCanvasStartsClear
