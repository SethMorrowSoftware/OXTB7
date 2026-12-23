script "oxtb7DarkLookButtonsTest"
-- The Dark look (lookAndFeel "Dark", which the IDE takes on Windows and
-- macOS in a dark desktop) draws a button's label white, and fills the
-- face of a hilited rectangle or round rect button with the hilite
-- colour, which it gives as white where none is set. The label of such a
-- button was white on white: the Find window's sorted column header,
-- "Name", was a blank white box. engine/src/buttondraw.cpp draws the label
-- black where the face it is on and its own colour are both light. A
-- button whose colours a stack sets apart draws as before. The same was
-- true of a face that is not hilited where the button sets its own light
-- backColor (a white option menu): checkOwnFaces.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/dark-look-buttons.livecodescript
--
--    OXTB7_TEST_OUT  file to write the results to: a PASS, FAIL or SKIP
--                    line for each check, then DONE

local sOut

on startup
   local tLook
   put the lookAndFeel into tLook
   try
      checkTheDarkLook
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   set the lookAndFeel to tLook
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

command checkTheDarkLook
   local tInk
   set the lookAndFeel to "Dark"
   check "the look is Dark", the lookAndFeel, "Dark"
   create invisible stack "oxtb7DarkLook"
   set the defaultStack to "oxtb7DarkLook"
   set the rect of stack "oxtb7DarkLook" to 100, 100, 500, 300
   set the backColor of stack "oxtb7DarkLook" to "30,30,30"
   create image "Picture"
   repeat for each item tStyle in "rectangle,roundrect"
      create button tStyle
      set the style of button tStyle to tStyle
      set the opaque of button tStyle to true
      set the label of button tStyle to "MMMMMM"
      set the textSize of button tStyle to 14
      set the rect of button tStyle to 10, 10, 150, 40
      -- not hilited: light words on the dark face
      put inkOf(the long id of button tStyle) into tInk
      checkMeasured "a" && tStyle && "button's label is light on its dark face", \
            item 1 of tInk < 128 and item 3 of tInk > 0, true
      -- hilited: the face is white, and the words are dark on it
      set the hilite of button tStyle to true
      put inkOf(the long id of button tStyle) into tInk
      check "hilited, its face is light", item 1 of tInk >= 128, true
      checkMeasured "and its label is dark on it", item 2 of tInk > 0, true
      -- colours a stack sets: light words on a dark hilite, kept
      set the hiliteColor of button tStyle to "0,0,128"
      set the foreColor of button tStyle to "255,255,255"
      put inkOf(the long id of button tStyle) into tInk
      check "with a dark hilite colour set, its face is dark", item 1 of tInk < 128, true
      checkMeasured "and its label is still light", item 3 of tInk > 0, true
      -- a light label set on a light hilite is made readable too
      set the hiliteColor of button tStyle to "255,255,200"
      put inkOf(the long id of button tStyle) into tInk
      checkMeasured "with a light hilite colour set, its light label is drawn dark", item 2 of tInk > 0, true
      delete button tStyle
   end repeat
   checkOwnFaces
end checkTheDarkLook

-- A face that is not hilited, whose colour the button sets itself: a menu
-- button a stack gave a white backColor had its label drawn in the Dark
-- look's white, on white. The label is dark on a light face of the
-- button's own and light on a dark one; a button that sets no backColor
-- keeps the look's light label.
command checkOwnFaces
   local tInk, tName
   repeat for each item tMode in "option,pulldown,popup,rectangle"
      put "own" & tMode into tName
      create button tName
      if tMode is "rectangle" then
         set the style of button tName to "rectangle"
      else
         set the style of button tName to "menu"
         set the menuMode of button tName to tMode
         set the text of button tName to "MMMMMM" & return & "WWWWWW"
      end if
      set the opaque of button tName to true
      set the label of button tName to "MMMMMM"
      set the textSize of button tName to 14
      set the rect of button tName to 10, 60, 200, 90
      put inkOf(the long id of button tName) into tInk
      checkMeasured "with no backColor of its own, a" && tMode && "button's label is light", item 3 of tInk > 0, true
      set the backColor of button tName to "255,255,255"
      put inkOf(the long id of button tName) into tInk
      check "with a white backColor of its own, a" && tMode && "button's face is light", item 1 of tInk, 255
      checkMeasured "and its label is dark on it", item 2 of tInk > 20, true
      set the backColor of button tName to "20,20,60"
      put inkOf(the long id of button tName) into tInk
      check "with a dark backColor of its own, its face is dark", item 1 of tInk, 0
      checkMeasured "and its label is light on it", item 3 of tInk > 20, true
      set the foreColor of button tName to "0,0,0"
      put inkOf(the long id of button tName) into tInk
      checkMeasured "a dark label set on the dark face is drawn light", item 3 of tInk > 20, true
      delete button tName
   end repeat
end checkOwnFaces

-- Of the middle of pButton as it is drawn (its border left out): the
-- lightness of its face (the pixel most there are of, 0 or 255), and how
-- many pixels are dark, and how many light
function inkOf pButton
   local tWidth, tHeight, tData, tDark, tLight, tRow
   export snapshot from pButton to image "Picture" as PNG
   put the width of image "Picture" into tWidth
   put the height of image "Picture" into tHeight
   put the imageData of image "Picture" into tData
   put 0 into tDark
   put 0 into tLight
   repeat with y = 5 to tHeight - 6
      put y * tWidth * 4 into tRow
      repeat with x = 8 to tWidth - 9
         -- (each pixel: a pad byte, then red, green and blue)
         if byteToNum(byte (tRow + x * 4 + 3) of tData) < 128 then
            add 1 to tDark
         else
            add 1 to tLight
         end if
      end repeat
   end repeat
   -- the face is what there is more of; the words are the rest
   if tDark > tLight then return 0, tDark, tLight
   return 255, tDark, tLight
end inkOf

-- with -ui the engine on Windows loads no fonts: every word measures 0
-- wide, so a check of where words end has nothing to check there. Such
-- a check says SKIP, which tools/ci/ide_checks.py takes on Windows only.
function textIsMeasured
   return measureText("Words to measure", me) > 0
end textIsMeasured

command skip pName
   put "SKIP" && pName & ": this engine measures no text with -ui" & return after sOut
end skip

command checkMeasured pName, pGot, pWanted
   if textIsMeasured() then
      check pName, pGot, pWanted
   else
      skip pName
   end if
end checkMeasured

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check
