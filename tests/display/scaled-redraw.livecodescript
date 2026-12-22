script "oxtb7ScaledRedrawTest"
-- A window redrawn in part at a pixelScale other than 1, on Linux. The
-- engine keeps the part of a window that changed in the stack's pixels;
-- the window is drawn in the screen's (the stack's times the pixelScale).
-- engine/src/lnxstack.cpp handed that part to the window as it was, so at
-- Preferences > Appearance > Interface size 125% only about four fifths of
-- it was painted: a menu item's hilite stayed lit beside the next one, and
-- the Inspector, on a new pane, kept strips of the old one or black
-- (LittleNemo's report on a Raspberry Pi, forum p27832). A desktop that
-- keeps a window's pixels (most do now, and Raspberry Pi OS does) never
-- asks for the rest to be painted again.
--
-- A rectangle is drawn red in a window, then turned blue, which redraws
-- only the rectangle; the window's own pixels are then read from the
-- screen (import snapshot from window), and none of the rectangle may
-- still be red. At a pixelScale of 1 this is checked too, and must be as
-- before. On the released 7.4.5 engine, at 1.25 about a quarter of the
-- rectangle stays red.
--
-- Run by tools/ci/display_checks.py with the standalone engine and a
-- display (CI: xvfb-run), not with -ui, as it needs a real window:
--
--    standalone-community tests/display/scaled-redraw.livecodescript
--
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE
--
-- Where the engine cannot set the pixelScale (Windows and macOS), one PASS
-- line says there is nothing to check at another scale.

local sOut

on startup
   send "redrawRun" to me in 200 milliseconds
end startup

on redrawRun
   try
      checkRedraw 1
      if the usePixelScaling and the platform is "Linux" then
         set the pixelScale to 1.25
         checkRedraw 1.25
         set the pixelScale to 2
         checkRedraw 2
      else
         put "PASS this engine cannot set the pixelScale: nothing to check at another scale" & return after sOut
      end if
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end redrawRun

-- The rectangle redrawn at the pixelScale pScale, and what is left red
command checkRedraw pScale
   local tStack, tPicture, tData, tWidth, tLeft, tTop, tRight, tBottom, tRed, tBlue, tOffset, tR, tB
   put "oxtb7ScaledRedraw" into tStack
   if there is a stack tStack then delete stack tStack
   if there is a stack "oxtb7ScaledRedrawPicture" then delete stack "oxtb7ScaledRedrawPicture"
   create invisible stack tStack
   set the defaultStack to tStack
   set the rect of stack tStack to 200, 200, 500, 400
   set the backColor of stack tStack to "255,255,255"
   create graphic "Paint"
   set the style of graphic "Paint" to "rectangle"
   set the filled of graphic "Paint" to true
   set the lineSize of graphic "Paint" to 0
   set the backColor of graphic "Paint" to "255,0,0"
   set the rect of graphic "Paint" to 40, 40, 240, 140
   create invisible stack "oxtb7ScaledRedrawPicture"
   show stack tStack
   wait 2 seconds with messages
   set the backColor of graphic "Paint" of stack tStack to "0,0,255"
   wait 1 second with messages
   -- the window's pixels as the screen has them
   set the defaultStack to "oxtb7ScaledRedrawPicture"
   import snapshot from window (the windowID of stack tStack)
   put the long id of the last image of this card into tPicture
   put the imageData of tPicture into tData
   put the width of tPicture into tWidth
   check "at" && pScale & ", the window's picture is the stack's size at the scale (got" && \
         the width of tPicture & "x" & the height of tPicture & ")", \
         abs(the width of tPicture - 300 * pScale) <= 2 and abs(the height of tPicture - 200 * pScale) <= 2, true
   -- the rectangle on the screen, a pixel or two in from its edges
   put round(40 * pScale) + 2 into tLeft
   put round(40 * pScale) + 2 into tTop
   put round(240 * pScale) - 3 into tRight
   put round(140 * pScale) - 3 into tBottom
   put 0 into tRed
   put 0 into tBlue
   repeat with tY = tTop to tBottom step 2
      repeat with tX = tLeft to tRight step 2
         put (tY * tWidth + tX) * 4 into tOffset
         put byteToNum(byte tOffset + 2 of tData) into tR
         put byteToNum(byte tOffset + 4 of tData) into tB
         if tR > 200 and tB < 60 then add 1 to tRed
         if tB > 200 and tR < 60 then add 1 to tBlue
      end repeat
   end repeat
   check "at" && pScale & ", none of the rectangle is left red once it is redrawn blue (" & \
         tRed && "red," && tBlue && "blue)", tRed = 0 and tBlue > 0, true
   delete stack tStack
   delete stack "oxtb7ScaledRedrawPicture"
end checkRedraw

command check pWhat, pGot, pWant
   if pGot is pWant then
      put "PASS" && pWhat & return after sOut
   else
      put "FAIL" && pWhat & return after sOut
   end if
end check
