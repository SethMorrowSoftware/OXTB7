script "oxtb7ProjectBrowserTest"
-- Tools > Project Browser, reported from a Raspberry Pi 4 on 7.4.3: it
-- opened nothing. The menu opens stack "revProjectBrowser", which Home's
-- table of the IDE's stacks finds in palettes/revProjectBrowser.livecode,
-- and OXT Lite 7 had deleted that file. Once it opened, it listed OXTB7's
-- own libraries (oxtbToolbar, oxtUpdater) as the user's stacks: the
-- IDE's filter, revFilterStacksList, left out only names that begin with
-- "rev".
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/project-browser.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut

on startup
   try
      checkTheStack
      checkTheFilter
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

-- the IDE's own function (in Home), for the library's filter
function revEnvironmentToolsetPath
   return $OXTB7_TOOLSET
end revEnvironmentToolsetPath

command checkTheStack
   local tFile
   put $OXTB7_TOOLSET & "/palettes/revProjectBrowser.livecode" into tFile
   check "the Project Browser's stack file is in the Toolset", there is a file tFile, true
   if there is not a file tFile then exit checkTheStack
   lock messages
   get the short name of stack tFile
   unlock messages
   check "it is the stack the Tools menu opens", it, "revProjectBrowser"
   -- the menu bar sends it refreshBrowser after Select All, Duplicate...
   check "it answers the menu bar's refreshBrowser", "on refreshBrowser" is in the script of stack "revProjectBrowser" or \
         "command refreshBrowser" is in the script of stack "revProjectBrowser", true
end checkTheStack

command checkTheFilter
   local tUser, tGot
   lock messages
   get the name of stack ($OXTB7_TOOLSET & "/libraries/revcommonlibrary.livecodescript")
   get the name of stack ($OXTB7_TOOLSET & "/libraries/oxtbtoolbar.livecodescript")
   get the name of stack ($OXTB7_TOOLSET & "/updates/oxtUpdater.livecodescript")
   create stack "My Stack"
   create stack "oxtbMine"
   put specialFolderPath("temporary") & "/oxtb7-project-browser-test.oxtstack" into tUser
   save stack "oxtbMine" as tUser
   unlock messages
   start using stack "revcommonlibrary"
   insert the script of me into back
   put revFilterStacksList("oxtbToolbar" & return & "My Stack" & return & "oxtUpdater" & return & \
         "revSomething" & return & "oxtbMine" & return & "Message Box") into tGot
   replace return with comma in tGot
   check "the IDE's own stacks are left out, the user's kept (a saved one too)", tGot, "My Stack,oxtbMine"
   delete file tUser
end checkTheFilter

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check
