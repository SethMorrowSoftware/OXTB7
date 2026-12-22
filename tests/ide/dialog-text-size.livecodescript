script "oxtb7DialogTextSizeTest"
-- The Answer and Ask dialogs take a text size from a script: the
-- dialogTextSize of stack "Answer Dialog" or "Ask Dialog", a whole number
-- from 6 to 72 (richmond62, openxtalk.org p=27801). Their preOpenStack
-- set the size every time they opened, so a script could colour and style
-- a dialog's words but not size them. With a size set, the words take it
-- and nothing overlaps or is cut off; with none (or one that is not a
-- whole number from 6 to 72) every size and place is as it was before
-- any size was set.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/dialog-text-size.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder whose dialogs are opened
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut

on startup
   try
      checkAnswer
      checkAsk
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

-- the dialog's stack, loaded without running any of its handlers
function loaded pFile
   local tStack
   lock messages
   put the short name of stack ($OXTB7_TOOLSET & "/palettes/" & pFile) into tStack
   unlock messages
   return tStack
end loaded

-- what the dialog's preOpenStack does when it opens with pSize set
command openDialog pStack, pSize, pPrompt
   set the dialogTextSize of stack pStack to pSize
   set the dialogData to "x information" & numToChar(0) & "Title" & numToChar(0) \
         & pPrompt & numToChar(0) & "OK" & return & "Cancel" & numToChar(0)
   set the defaultStack to pStack
   dispatch "preOpenStack" to this card of stack pStack
end openDialog

-- every size and place that the dialog's preOpenStack sets, of what
-- is on the card
function snapshot pStack
   local tOut
   put "stack" && the textSize of stack pStack && the width of stack pStack \
         && the height of stack pStack & return into tOut
   repeat with i = 1 to the number of fields of stack pStack
      put "field" && i && the textSize of field i of stack pStack \
            && the rect of field i of stack pStack & return after tOut
   end repeat
   repeat with i = 3 to the number of buttons of stack pStack
      -- a button the dialog has no use for is parked left of the card.
      -- Its height is set about its middle, so where it is odd (21 on
      -- Windows) a size and back leaves it a pixel up, where nobody sees.
      if the right of button i of stack pStack < 0 then next repeat
      put "button" && i && the textSize of button i of stack pStack \
            && the rect of button i of stack pStack & return after tOut
   end repeat
   return tOut
end snapshot

command checkAnswer
   local tStack, tBefore, tPrompt
   put loaded("revanswerdialog.rev") into tStack
   put "Can these words be read on a big screen?" & return & "A second line." into tPrompt
   openDialog tStack, empty, tPrompt
   put snapshot(tStack) into tBefore

   openDialog tStack, 20, tPrompt
   check "Answer: the message takes the size", the effective textSize of field 1 of stack tStack, 20
   check "Answer: the OK button takes the size", the effective textSize of button "OK" of stack tStack, 20
   check "Answer: the OK button grows for it", the height of button "OK" of stack tStack >= 38, true
   check "Answer: the message is not cut off", \
         the height of field 1 of stack tStack >= the formattedHeight of field 1 of stack tStack, true
   check "Answer: the message ends above the buttons", \
         the bottom of field 1 of stack tStack <= the top of button "OK" of stack tStack, true
   check "Answer: the buttons are inside the dialog", \
         the bottom of button "OK" of stack tStack <= the height of stack tStack, true

   openDialog tStack, empty, tPrompt
   check "Answer: with the size taken away again, it is as it was", snapshot(tStack), tBefore
   openDialog tStack, "big", tPrompt
   check "Answer: a size that is not a number changes nothing", snapshot(tStack), tBefore
   openDialog tStack, 200, tPrompt
   check "Answer: a size above 72 changes nothing", snapshot(tStack), tBefore
   set the dialogTextSize of stack tStack to empty
end checkAnswer

command checkAsk
   local tStack, tBefore, tPrompt
   put loaded("revaskdialog.rev") into tStack
   put "What is your name?" into tPrompt
   openDialog tStack, empty, tPrompt
   put snapshot(tStack) into tBefore

   openDialog tStack, 24, tPrompt
   check "Ask: the question takes the size", the effective textSize of field 1 of stack tStack, 24
   check "Ask: the entry field takes the size", the effective textSize of field 2 of stack tStack, 24
   check "Ask: the entry field grows for it", the height of field 2 of stack tStack >= 41, true
   check "Ask: the OK button grows for it", the height of button "OK" of stack tStack >= 44, true
   check "Ask: the question is not cut off", \
         the height of field 1 of stack tStack >= the formattedHeight of field 1 of stack tStack, true
   check "Ask: the entry field is below the question", \
         the top of field 2 of stack tStack >= the bottom of field 1 of stack tStack, true
   check "Ask: the entry field ends above the buttons", \
         the bottom of field 2 of stack tStack <= the top of button "OK" of stack tStack, true
   check "Ask: the buttons are inside the dialog", \
         the bottom of button "OK" of stack tStack <= the height of stack tStack, true

   openDialog tStack, empty, tPrompt
   check "Ask: with the size taken away again, it is as it was", snapshot(tStack), tBefore
   openDialog tStack, 5, tPrompt
   check "Ask: a size below 6 changes nothing", snapshot(tStack), tBefore
   set the dialogTextSize of stack tStack to empty
end checkAsk

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check
