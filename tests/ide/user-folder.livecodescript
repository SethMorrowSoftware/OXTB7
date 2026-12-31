script "oxtb7UserFolderTest"
-- The user's OXTB folder (My OXTB in Documents, ~/my_oxtb on Linux), where
-- plugins, externals and the extra standalone engines go. Home worked out
-- where it is and Preferences showed it, but nothing made it: LiveCode's
-- installer had, and OXTB7's downloads have none (forum p28071). Home
-- (revInternal__SetupCustomizationPath, as tools/branding/patch_stacks.py
-- leaves it) now makes it as the IDE starts, with a Plugins and an
-- Externals folder in it:
--  * on a first start, and when it is there without them;
--  * not while OXT Lite 7's folder (My OXTL) is there and it is not: that
--    one stays in use, and is left as it is;
--  * not when a folder was chosen in Preferences.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/user-folder.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut, sBase

on startup
   try
      checkUserFolder
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

command checkUserFolder
   local tFolderBefore
   put $OXTB7_TEST_OUT & "-homes" into sBase
   replace "\" with slash in sBase
   create folder sBase
   -- its path as the engine gives it (on macOS the temporary folder's is
   -- through a link, /var for /private/var, which Linux's branch follows)
   put the folder into tFolderBefore
   set the folder to sBase
   put the folder into sBase
   set the folder to tFolderBefore
   lock messages
   create stack "revPreferences"
   create stack "homeHandlers"
   set the script of stack "homeHandlers" to handlersOfHome()
   check "Home's two handlers were found and compile", the result, empty
   -- each system's branch, on whichever system runs this
   checkOn "Linux", "my_oxtb", "my_oxtl"
   checkOn "Windows", "My OXTB", "My OXTL"
   checkOn "MacOS X", "My OXTB", "My OXTL"
   unlock messages
end checkUserFolder

-- Home's own handlers, with the places where a user's folders are ("~",
-- specialFolderPath) read from a folder of this test, and a log that is
-- not kept
function handlersOfHome
   local tHome, tScript
   get the name of stack ($OXTB7_TOOLSET & "/home.rev")
   put the script of stack ($OXTB7_TOOLSET & "/home.rev") into tHome
   put "local sCustomizationPath, sPlatform, sPlace" & return into tScript
   put handlerOf("command revInternal__SetupCustomizationPath", tHome) after tScript
   put handlerOf("private command revInternal__EnsureFolder pFolder", tHome) after tScript
   replace "set the folder to " & quote & "~" & quote with "set the folder to sPlace" in tScript
   replace "specialFolderPath(" with "placeOf(" in tScript
   put "function placeOf pWhich" & return & "return sPlace" & return & "end placeOf" & return after tScript
   put "function revEnvironmentPlatform" & return & "return sPlatform" & return & "end revEnvironmentPlatform" & return after tScript
   put "command revInternal__Log" & return & "end revInternal__Log" & return after tScript
   put "function pathOn pPlatform, pPlace" & return & "put pPlatform into sPlatform" & return & \
         "put pPlace into sPlace" & return & "put empty into sCustomizationPath" & return & \
         "revInternal__SetupCustomizationPath" & return & "return sCustomizationPath" & return & "end pathOn" & return after tScript
   return tScript
end handlersOfHome

function handlerOf pFirst, pScript
   local tFrom, tTo, tName
   put lineOffset(return & pFirst & return, return & pScript & return) into tFrom
   if tFrom is 0 then throw "Home has no" && pFirst
   put word 2 of pFirst into tName
   if tName is "command" then put word 3 of pFirst into tName
   put lineOffset(return & "end" && tName & return, return & pScript & return) into tTo
   return line tFrom to tTo of pScript & return
end handlerOf

command checkOn pPlatform, pOurs, pLite
   local tPlace, tFolderBefore
   put the folder into tFolderBefore

   put newPlace(pPlatform && "first") into tPlace
   check pPlatform & ", a first start: the folder is OXTB7's", pathIn(pPlatform, tPlace), tPlace & slash & pOurs
   check pPlatform & ": it is made, with its two folders", foldersIn(tPlace), \
         pOurs & comma & pOurs & "/Externals" & comma & pOurs & "/Plugins"
   check pPlatform & ": the current folder is as it was", the folder, tFolderBefore

   -- the next start: what the user put there stays
   put "mine" into URL ("file:" & tPlace & slash & pOurs & "/Plugins/mine.txt")
   check pPlatform & ", the next start: the same folder", pathIn(pPlatform, tPlace), tPlace & slash & pOurs
   check pPlatform & ": what is in it stays", URL ("file:" & tPlace & slash & pOurs & "/Plugins/mine.txt"), "mine"

   -- made by hand, or by unzipping OXTB7-runtimes.zip
   put newPlace(pPlatform && "own") into tPlace
   create folder (tPlace & slash & pOurs)
   check pPlatform & ", a folder without them: it is used", pathIn(pPlatform, tPlace), tPlace & slash & pOurs
   check pPlatform & ": and gets its two folders", foldersIn(tPlace), \
         pOurs & comma & pOurs & "/Externals" & comma & pOurs & "/Plugins"

   put newPlace(pPlatform && "lite") into tPlace
   create folder (tPlace & slash & pLite)
   check pPlatform & ", only OXT Lite 7's folder: it is used", pathIn(pPlatform, tPlace), tPlace & slash & pLite
   check pPlatform & ": it is left as it is, and no other is made", foldersIn(tPlace), pLite

   put newPlace(pPlatform && "both") into tPlace
   create folder (tPlace & slash & pLite)
   create folder (tPlace & slash & pOurs)
   check pPlatform & ", both folders: OXTB7's is used", pathIn(pPlatform, tPlace), tPlace & slash & pOurs

   put newPlace(pPlatform && "chosen") into tPlace
   set the cCustomizationPath of stack "revPreferences" to tPlace & "/elsewhere"
   check pPlatform & ", a folder chosen in Preferences: it is used", pathIn(pPlatform, tPlace), tPlace & "/elsewhere"
   check pPlatform & ": and nothing is made", foldersIn(tPlace), empty
   set the cCustomizationPath of stack "revPreferences" to empty
end checkOn

function newPlace pName
   replace space with "-" in pName
   create folder (sBase & slash & pName)
   return sBase & slash & pName
end newPlace

function pathIn pPlatform, pPlace
   return value("pathOn(" & quote & pPlatform & quote & comma & quote & pPlace & quote & ")", stack "homeHandlers")
end pathIn

-- the folders in a folder, and those in them, sorted, as items
function foldersIn pPlace
   local tOut, tKept
   put the folder into tKept
   repeat for each line tFolder in subfolders(pPlace)
      put tFolder & return after tOut
      repeat for each line tInside in subfolders(pPlace & slash & tFolder)
         put tFolder & slash & tInside & return after tOut
      end repeat
   end repeat
   set the folder to tKept
   sort lines of tOut
   replace return with comma in tOut
   if tOut is empty then return empty
   return char 1 to -2 of tOut
end foldersIn

function subfolders pFolder
   local tFolders
   set the folder to pFolder
   put the folders into tFolders
   filter tFolders without ".*"
   filter tFolders without empty
   return tFolders
end subfolders

command check pWhat, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pWhat & return after sOut
   else
      put "FAIL" && pWhat & ": got '" & pGot & "', wanted '" & pWanted & "'" & return after sOut
   end if
end check
