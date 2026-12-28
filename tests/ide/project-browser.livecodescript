script "oxtb7ProjectBrowserTest"
-- Tools > Project Browser, reported from a Raspberry Pi 4 on 7.4.3: it
-- opened nothing. The menu opens stack "revProjectBrowser", which Home's
-- table of the IDE's stacks finds in palettes/revProjectBrowser.livecode,
-- and OXT Lite 7 had deleted that file. Once it opened, it listed OXTB7's
-- own libraries (oxtbToolbar, oxtUpdater) as the user's stacks: the
-- IDE's filter, revFilterStacksList, left out only names that begin with
-- "rev".
--
-- In a dark IDE each of its rows was boxed in white: the browser coloured
-- its rows' words as it opened (reColorObjectList) but not the lines down
-- a row's left edge and under it, which stayed the light greys they were
-- saved with. It colours them too, from ideColorGet's table: in a light
-- IDE the greys they were saved with, in a dark one dark greys.
--
-- While its window was resized, each step laid out all 50 rows again
-- (slow on a Raspberry Pi Zero: LittleNemo, openxtalk.org p=27994), and
-- ended with an error, "can't find handler", as it remembered the
-- window's size. It lays out the rows that show, and ends without one.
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
      checkTheRowLines
      checkTheResize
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

-- and the one for the chosen objects: none are
function revPaletteObjects
end revPaletteObjects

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

-- the IDE is light or dark as the desktop is where this runs: the lines
-- take the colours ideColorGet has for it, which in a light one are the
-- colours they were saved with
command checkTheRowLines
   local tList, tRow, tSaved, tDark
   lock messages
   get the name of stack ($OXTB7_TOOLSET & "/palettes/revCore.livecode")
   unlock messages
   start using stack "revCore"
   put the long id of group "object list" of card "treeView" of stack "revProjectBrowser" into tList
   put (the systemAppearance is "dark") into tDark
   repeat for each item tRow in "line1,line50"
      put the long id of group tRow of tList into tRow
      put the foregroundColor of graphic "left_border_1" of tRow & "/" & the foregroundColor of graphic "left_border_2" of tRow \
            & "/" & the foregroundColor of graphic "bottom_border" of tRow into tSaved
      check "a row's lines are saved light", tSaved, "225,225,225/255,255,255/234,234,234"
      set the foregroundColor of graphic "left_border_1" of tRow to "255,0,0"
      set the foregroundColor of graphic "left_border_2" of tRow to "255,0,0"
      set the foregroundColor of graphic "bottom_border" of tRow to "255,0,0"
      set the textColor of field "name" of tRow to "255,0,0"
   end repeat
   lock screen
   send "reColorObjectList" to tList
   unlock screen
   repeat for each item tRow in "line1,line50"
      put the long id of group tRow of tList into tRow
      check "the browser colours a row's left line", the foregroundColor of graphic "left_border_1" of tRow, ideColorGet("border")
      check "its second left line", the foregroundColor of graphic "left_border_2" of tRow, ideColorGet("border_hilite")
      check "the line under it", the foregroundColor of graphic "bottom_border" of tRow, ideColorGet("border_muted")
      check "and its name, as before", the textColor of field "name" of tRow, ideColorGet("text")
      if tDark then
         check "dark: the left line is a dark grey", the foregroundColor of graphic "left_border_1" of tRow, "65,65,65"
         check "dark: the line under it too", the foregroundColor of graphic "bottom_border" of tRow, "55,55,55"
      else
         check "light: the lines are as they were saved", the foregroundColor of graphic "left_border_1" of tRow & "/" & \
               the foregroundColor of graphic "left_border_2" of tRow & "/" & the foregroundColor of graphic "bottom_border" of tRow, \
               "225,225,225/255,255,255/234,234,234"
      end if
   end repeat
end checkTheRowLines

command checkTheResize
   local tError, tRow, tList
   put the long id of group "object list" of card "treeView" of stack "revProjectBrowser" into tList
   lock messages
   get the name of stack ($OXTB7_TOOLSET & "/palettes/revProjectInformationLibrary.livecode")
   start using it
   if there is not a stack "revPreferences" then create invisible stack "revPreferences"
   set the cProjectBrowserRect of stack "revPreferences" to empty
   create invisible stack "oxtb7RowCounter"
   set the script of stack "oxtb7RowCounter" to "on layoutByType" & return & "global gRowsLaidOut" & return & \
         "add 1 to gRowsLaidOut" & return & "pass layoutByType" & return & "end layoutByType"
   unlock messages
   global gRowsLaidOut
   -- the rows' own script has layoutByType: count what is sent to them
   put 0 into gRowsLaidOut
   insert the script of stack "oxtb7RowCounter" into front
   try
      send "resizeStack 400,500,300,400" to stack "revProjectBrowser"
   catch tError
   end try
   remove the script of stack "oxtb7RowCounter" from front
   check "a resize ends without an error", line 1 of tError, empty
   check "it does not lay out the rows that do not show", gRowsLaidOut < 50, true
   check "it remembers the window's size", the cProjectBrowserRect of stack "revPreferences", the rect of stack "revProjectBrowser"
   check "the scroll bar goes with the list", the thumbSize of scrollbar "objectListScrollbar" of stack "revProjectBrowser", the height of tList
end checkTheResize

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check
