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

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check
