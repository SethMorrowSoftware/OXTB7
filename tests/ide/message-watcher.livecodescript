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

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check
