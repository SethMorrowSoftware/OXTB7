script "oxtb7MessageWatcherTest"
-- The Message Watcher hides the IDE's own messages (its "IDE Messages"
-- suppression, on by default), and asks revOKTarget in
-- revfrontscriptlibrary which stacks are the IDE's. OXTB7's own stacks
-- are named oxt..., not rev..., so the Tools palette's quarter-second
-- timer in oxtbtoolbar filled the watcher with oxtbTmTick, oxtbModern
-- and oxtbLook. revOKTarget now counts a stack named oxt... as the IDE's
-- when it is a file in the Toolset folder; a user's stack of such a name
-- elsewhere is still the user's, and nothing else changes.
--
-- Its Message Type field started 10 pixels inside its label, "Message
-- Type:", where Linux's fonts draw the colon, so the words touched the
-- field's border. resizeStack now starts the field 4 pixels after the
-- label's words, and where they are narrower, where it started before.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/message-watcher.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut

on startup
   try
      checkMessageWatcher
      checkTypeField
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

command checkMessageWatcher
   local tFile, tWatcher, tCard
   lock messages
   get the name of stack ($OXTB7_TOOLSET & "/libraries/revfrontscriptlibrary.livecodescript")
   start using stack "revfrontscriptlibrary"
   get the name of stack ($OXTB7_TOOLSET & "/libraries/oxtbtoolbar.livecodescript")
   get the name of stack ($OXTB7_TOOLSET & "/libraries/oxtbhelp.livecodescript")
   get the name of stack ($OXTB7_TOOLSET & "/updates/oxtUpdater.livecodescript")
   -- a user's stacks, one with a name like the IDE's
   create stack "oxtbMine"
   create stack "My Stack"
   put specialFolderPath("temporary") & "/oxtbSaved-" & the seconds & ".livecode" into tFile
   create stack "oxtbSaved"
   set the filename of stack "oxtbSaved" to tFile
   save stack "oxtbSaved"
   unlock messages

   check "oxtbtoolbar is the IDE's", revOKTarget(the long id of stack "oxtbtoolbar"), true
   check "oxtbhelp is the IDE's", revOKTarget(the long id of stack "oxtbhelp"), true
   check "oxtUpdater is the IDE's", revOKTarget(the long id of stack "oxtUpdater"), true
   check "a handler of oxtbtoolbar is the IDE's", revOKTarget("stack" && quote & the effective filename of stack "oxtbtoolbar" & quote), true
   check "a rev stack is the IDE's, as before", revOKTarget(the long id of stack "revfrontscriptlibrary"), true
   check "a user's stack named oxtb... is the user's", revOKTarget(the long id of stack "oxtbMine"), false
   check "and saved outside the Toolset, still the user's", revOKTarget(the long id of stack "oxtbSaved"), false
   check "any other user's stack is the user's, as before", revOKTarget(the long id of stack "My Stack"), false
   check "a control of a user's stack is the user's", revOKTarget("button id 1003 of card id 1002 of" && the long id of stack "My Stack"), false

   -- the Message Watcher itself, with the IDE's messages hidden
   lock messages
   create stack "revPreferences"
   set the suppressIDE of stack "revPreferences" to true
   get the name of stack ($OXTB7_TOOLSET & "/palettes/revmessagewatcher.rev")
   put the short name of stack ($OXTB7_TOOLSET & "/palettes/revmessagewatcher.rev") into tWatcher
   put the long id of card 1 of stack tWatcher into tCard
   set the hilite of button "Active" of tCard to true
   put empty into field "Messages" of tCard
   unlock messages
   dispatch "recordMessage" to tCard with "handler", "oxtbTmTick", the long id of stack "oxtbtoolbar", "handled"
   dispatch "recordMessage" to tCard with "handler", "oxtbModern", the long id of stack "oxtbtoolbar", "handled"
   check "the watcher hides the Tools palette's timer", field "Messages" of tCard, empty
   dispatch "recordMessage" to tCard with "handler", "mouseUp", the long id of stack "oxtbMine", "handled"
   check "it shows a user's stack's message", word 1 of line 1 of field "Messages" of tCard, "mouseUp"
   lock messages
   set the suppressIDE of stack "revPreferences" to false
   unlock messages
   dispatch "recordMessage" to tCard with "handler", "oxtbTmTick", the long id of stack "oxtbtoolbar", "handled"
   check "with the IDE's messages shown, it shows the timer too", word 1 of line 2 of field "Messages" of tCard, "oxtbTmTick"
   lock messages
   delete file tFile
end checkMessageWatcher

-- the Message Type field after its label, as the window opens and as it
-- is resized: in the engine's own fonts, in larger words that are wider
-- than the field's old place in any font, and in narrower ones
command checkTypeField
   local tWatcher, tCard, tLabel, tField
   lock messages
   if there is not a stack "revPreferences" then create stack "revPreferences"
   get the name of stack ($OXTB7_TOOLSET & "/palettes/revmessagewatcher.rev")
   put the short name of stack ($OXTB7_TOOLSET & "/palettes/revmessagewatcher.rev") into tWatcher
   go stack tWatcher
   put the long id of this card of stack tWatcher into tCard
   put the long id of field "Type Label" of tCard into tLabel
   put the long id of field "Message Type" of tCard into tField
   set the defaultStack to tWatcher
   unlock messages

   dispatch "resizeStack" to tCard
   check "the label has words", the formattedWidth of tLabel > 0, true
   check "the field starts after the label's words, or where it did", \
         the left of tField, max(labelWords(tLabel) + 4, the right of tLabel - 10)
   check "it ends 8 pixels from the window's edge", the right of tField, the width of tCard - 8
   check "it is beside its label", the top of tField, the top of tLabel
   check "it is as tall as before", the height of tField, 23
   check "Object Name ends where it does", the right of field "Object Name" of tCard, the width of tCard - 8

   lock messages
   set the textSize of tLabel to 18
   set the width of stack tWatcher to the width of stack tWatcher + 60
   unlock messages
   dispatch "resizeStack" to tCard
   checkMeasured "larger words reach past the field's old place", labelWords(tLabel) > the right of tLabel - 10, true
   checkMeasured "the field starts 4 pixels after them", the left of tField, labelWords(tLabel) + 4
   check "and ends 8 pixels from the wider window's edge", the right of tField, the width of tCard - 8

   lock messages
   set the textSize of tLabel to 8
   unlock messages
   dispatch "resizeStack" to tCard
   check "with narrower words, where it started before", the left of tField, the right of tLabel - 10
   check "and still to 8 pixels from the edge", the right of tField, the width of tCard - 8
   lock messages
   set the textSize of tLabel to empty
   close stack tWatcher
   unlock messages
end checkTypeField

-- where a label field's words end
function labelWords pLabel
   return the left of pLabel + the formattedWidth of pLabel - the rightMargin of pLabel
end labelWords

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
