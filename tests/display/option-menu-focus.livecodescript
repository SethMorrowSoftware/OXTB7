script "oxtb7OptionMenuFocusTest"
-- The label of an option menu that has the focus can be read with a GTK
-- theme.
--
-- An option menu keeps the focus after a choice. Its label then took the
-- colour of words on the hilite colour, which the menu is filled with, but a
-- GTK theme draws the whole menu over that fill: the label was white on the
-- theme's light grey until something else had the focus (LittleNemo's report
-- on a Raspberry Pi, forum p28025; engine/src/buttondraw.cpp).
--
-- Four menus are shown without the focus and with it. The pixels of the
-- label's own colour on the screen (import snapshot from window) must be as
-- many with it as without. On the released 7.4.5 engine there are none.
--
-- Run by tools/ci/display_checks.py with the standalone engine and a
-- display (CI: xvfb-run), not with -ui, as it needs a real window:
--
--    standalone-community tests/display/option-menu-focus.livecodescript
--
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

constant kStack = "oxtb7OptionMenuFocus"
constant kPicture = "oxtb7OptionMenuFocusPicture"

-- each menu's name and what to call it
constant kMenus = "Plain,an option menu;Clear,one that is not opaque;Bare,one without a border;Blue,one with a colour of its own"

local sOut

on startup
   send "focusRun" to me in 200 milliseconds
end startup

on focusRun
   local tMenus, tWithout, tWith, tName, tWhat
   try
      -- (a screen that is not 96 dpi, as Xvfb's is not, gives another scale)
      if the usePixelScaling and the platform is "Linux" then set the pixelScale to 1
      buildStack
      put kMenus into tMenus
      replace ";" with return in tMenus
      repeat for each line tMenu in tMenus
         put item 1 of tMenu into tName
         put item 2 of tMenu into tWhat
         focus on nothing
         wait 200 milliseconds with messages
         put labelPixels(tName) into tWithout
         focus on button tName of stack kStack
         wait 200 milliseconds with messages
         check tWhat && "takes the focus", the short name of the focusedObject is tName
         put labelPixels(tName) into tWith
         check tWhat && "shows its label without it (" & tWithout && "pixels)", tWithout > 30
         check tWhat && "shows as much of it with the focus (" & tWith && "pixels of" && tWithout & ")", tWith is tWithout
      end repeat
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end focusRun

command buildStack
   local tTop
   create invisible stack kStack
   set the defaultStack to kStack
   set the rect of stack kStack to 200, 200, 500, 400
   put 10 into tTop
   repeat for each item tName in "Plain,Clear,Bare,Blue"
      create button tName
      set the style of button tName to "menu"
      set the menuMode of button tName to "option"
      set the text of button tName to "MMMMM" & return & "Other"
      set the menuHistory of button tName to 1
      set the label of button tName to "MMMMM"
      set the textSize of button tName to 14
      set the textStyle of button tName to "bold"
      set the traversalOn of button tName to true
      set the opaque of button tName to tName is not "Clear"
      set the showBorder of button tName to tName is not "Bare"
      set the foregroundColor of button tName to "0,0,0"
      set the rect of button tName to 20, tTop, 220, tTop + 30
      add 45 to tTop
   end repeat
   set the foregroundColor of button "Blue" to "0,0,255"
   create invisible stack kPicture
   show stack kStack
   set the defaultStack to kStack
   wait 1 second with messages
end buildStack

-- How many pixels inside the menu, away from its edges, its focus line and
-- its arrow, are of its label's colour
function labelPixels pName
   local tRect, tPicture, tData, tWidth, tPixel, tCount, tSaved, tOffset, tColour
   put the rect of button pName of stack kStack into tRect
   put the foregroundColor of button pName of stack kStack into tColour
   put numToByte(item 1 of tColour) & numToByte(item 2 of tColour) & numToByte(item 3 of tColour) into tPixel
   put the defaultStack into tSaved
   set the defaultStack to kPicture
   import snapshot from window (the windowID of stack kStack)
   put the long id of the last image of this card into tPicture
   put the imageData of tPicture into tData
   put the width of tPicture into tWidth
   put 0 into tCount
   repeat with tY = item 2 of tRect + 7 to item 4 of tRect - 8
      repeat with tX = item 1 of tRect + 10 to item 3 of tRect - 50
         put (tY * tWidth + tX) * 4 into tOffset
         if byte tOffset + 2 to tOffset + 4 of tData is tPixel then add 1 to tCount
      end repeat
   end repeat
   delete tPicture
   set the defaultStack to tSaved
   return tCount
end labelPixels

command check pWhat, pOK
   if pOK then
      put "PASS" && pWhat & return after sOut
   else
      put "FAIL" && pWhat & return after sOut
   end if
end check
