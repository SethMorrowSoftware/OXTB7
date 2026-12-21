script "oxtb7ToolsPaletteTest"
-- The modern Tools palette (libraries/oxtbtoolbar.livecodescript) as
-- revTools opens it. Reported from a Raspberry Pi 4 on 7.4.3:
--
--  - Clicking Run or Edit on the palette threw "can't set layer (card not
--    open, or control in group)" from oxtbTmShowTool: it set the layer of
--    a picture inside the palette's group, which the engine refuses.
--  - The palette opened as the classic one and was made modern only after
--    its window showed (send in 0 milliseconds), so a slow machine showed
--    the classic palette, then a taller window drawn part by part.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/tools-palette.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder whose palette is tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut

on startup
   try
      openPalette
      checkOpened
      -- what the palette sent itself in 0 milliseconds has run
      wait 300 milliseconds with messages
      checkRunAndEdit
      checkPaintTools
      checkSmallMenus
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   finish
end startup

command finish
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end finish

-- An error in the IDE's scripts is a failure, not a dialog no one answers
on errorDialog pError
   put "FAIL error:" && line 1 of pError & return after sOut
end errorDialog

-- revTools opened as the IDE opens it, its preOpenStack and all, with the
-- stacks that script reads: the preferences (the modern look, hunter
-- green, is the default), the toolbar library and the IDE's pictures
command openPalette
   local tToolset
   put $OXTB7_TOOLSET into tToolset
   lock messages
   create stack "revPreferences"
   get the name of stack (tToolset & "/libraries/oxtbtoolbar.livecodescript")
   get the name of stack (tToolset & "/palettes/revicons.rev")
   get the name of stack (tToolset & "/palettes/revtools.rev")
   unlock messages
   start using stack "oxtbToolbar"
   insert the script of me into front
   check "the modern look is the one chosen", value("oxtbModern()", stack "oxtbToolbar"), true
   go stack "revTools"
end openPalette

-- Before anything sent "in 0 milliseconds" has run: the palette is modern
-- already, and its window is the modern palette's height
command checkOpened
   local tGroup
   check "the palette is modern as it opens", there is a group "oxtbModern" of card 1 of stack "revTools", true
   if there is no group "oxtbModern" of card 1 of stack "revTools" then exit checkOpened
   put the long id of group "oxtbModern" of card 1 of stack "revTools" into tGroup
   check "its window is the modern palette's height as it opens", \
         the height of stack "revTools", the bottom of graphic "oxtbTmBody" of tGroup
   check "the paint tools keep that height", \
         the cMaxHeight of button "paint and draw" of card 1 of stack "revTools" & comma & \
         the cMinHeight of button "paint and draw" of card 1 of stack "revTools", \
         the height of stack "revTools" & comma & the height of stack "revTools"
end checkOpened

-- Run and Edit, picked on the palette, light as the tool is, with no error,
-- and each one's picture stays over it
command checkRunAndEdit
   local tGroup, tA
   if there is no group "oxtbModern" of card 1 of stack "revTools" then exit checkRunAndEdit
   put the long id of group "oxtbModern" of card 1 of stack "revTools" into tGroup
   repeat for each item tKey in "Edit,Run,Edit"
      try
         dispatch "oxtbTmPick" to stack "oxtbToolbar" with tKey
         check "picking" && tKey && "throws no error", "none", "none"
      catch tError
         check "picking" && tKey && "throws no error", line 1 of tError, "none"
      end try
      if tKey is "Run" then
         check "Run chooses the browse tool", word 1 of the tool, "browse"
      else
         check "Edit chooses the pointer tool", word 1 of the tool, "pointer"
      end if
      check tKey && "is lit", the textColor of button ("oxtbTm" & tKey) of tGroup, "255,255,255"
   end repeat
   repeat for each item tKey in "Run,Edit"
      check tKey & "'s picture is over its button", \
            the layer of graphic ("oxtbTm" & tKey & "Mark") of tGroup > the layer of button ("oxtbTm" & tKey) of tGroup, true
   end repeat
end checkRunAndEdit

-- Showing and hiding the paint tools (revTools' own handlers, which the
-- Tools menu calls) keeps the modern palette's height
command checkPaintTools
   local tHeight
   if there is no group "oxtbModern" of card 1 of stack "revTools" then exit checkPaintTools
   put the height of stack "revTools" into tHeight
   send "paintToolsHide" to stack "revTools"
   check "hiding the paint tools keeps the palette's height", the height of stack "revTools", tHeight
   send "paintToolsShow" to stack "revTools"
   check "showing them keeps it", the height of stack "revTools", tHeight
end checkPaintTools

-- The small menus under the shapes and the paint tools are each one place
-- (19 pixels) wide, so each picture is drawn in its own place, over the
-- swatch of its colour, and no menu covers the one right of it. They were
-- 70 to 140 wide: the fill colour's bucket was drawn over the line
-- colour's pen, and a click on the line size's lines opened the line
-- colour (its button was over them)
constant kSmallMenuPairs = "Fill color,Bucket backcolor|Line color,Pen backcolor|Fill color paint,paint Bucket backcolor|Line color paint,paint Pen backcolor"

command checkSmallMenus
   local tPaint, tButton, tWide, tLine, tMenu, tSwatch, tRow, tKey, tA, tB, tOver
   put the long id of group "Graphics and paint" of card 1 of stack "revTools" into tPaint
   repeat with i = 1 to the number of buttons of tPaint
      put the long id of button i of tPaint into tButton
      if the style of tButton is not "menu" or the icon of tButton is 0 then next repeat
      if the width of tButton > 19 then put the short name of tButton & comma after tWide
      -- the ones in a row of the palette, by the row they are on
      if the top of tButton > 0 then put tButton & return after tRow[the top of tButton]
   end repeat
   check "every small menu with a picture is one place wide", tWide, empty
   set the lineDelimiter to "|"
   repeat for each line tLine in kSmallMenuPairs
      put item 1 of tLine into tMenu
      put item 2 of tLine into tSwatch
      put the rect of button tMenu of tPaint into tA
      put the rect of graphic tSwatch of tPaint into tB
      check tMenu & "'s button is over its swatch",             item 1 of tB >= item 1 of tA and item 3 of tB <= item 3 of tA, true
   end repeat
   set the lineDelimiter to return
   -- no two menus of a row over each other
   repeat for each key tKey in tRow
      repeat for each line tA in tRow[tKey]
         repeat for each line tB in tRow[tKey]
            if tA is tB then next repeat
            if min(the right of tA, the right of tB) > max(the left of tA, the left of tB) then
               put the short name of tA && "and" && the short name of tB & comma after tOver
            end if
         end repeat
      end repeat
   end repeat
   check "no small menu is over another", tOver, empty
   -- revTools puts the paint row's line size where a shape needs it, by
   -- loc: it stays one place wide there, over that place
   send "menuPick" && quote & "Rounded Rectangle Tool" & quote to button "reg poly" of group "paint" of tPaint
   check "the paint row's line size is over its place",          the rect of button "Paint Line size" of tPaint, the rect of button "Paint placeholder 1" of tPaint
   check "and the corner radius over the next",          the width of button "Paint Round radius" of tPaint & comma & the loc of button "Paint Round radius" of tPaint,          19 & comma & the loc of button "Paint placeholder 2" of tPaint
end checkSmallMenus

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check
