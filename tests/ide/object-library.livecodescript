script "oxtb7ObjectLibraryTest"
-- The Object Library's notes on its scripted controls' pictures. They said
-- to transfer the "Revolution Icons" library to your stack with the
-- Distribution Builder, names of 2004. Each now says where its pictures are
-- (Standard Images, revGeneralIcons) and what a standalone application
-- gets: the standalone builder copies the pictures a stack's buttons are
-- set to (icon, disabledIcon, hilitedIcon, visitedIcon and armedIcon), and
-- not one a script switches to from a custom property. So a control whose
-- script uses only those must say the builder copies them, and one that
-- switches to others must say to keep those in the stack. This checks the
-- notes against the controls themselves (tools/branding/patch_stacks.py
-- writes them).
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/object-library.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

constant kSetTo = "icon,disabledIcon,hilitedIcon,visitedIcon,armedIcon"

local sOut, sLibrary

on startup
   try
      lock messages
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revgeneralicons.rev")
      put $OXTB7_TOOLSET & "/../Resources/Object Libraries/revObjectLibrary.rev" into sLibrary
      get the name of stack sLibrary
      put the short name of stack sLibrary into sLibrary
      checkTheNotes
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   quit 0
end startup

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check

command checkTheNotes
   local tCopied, tKeep, tOld, tNote
   repeat with c = 1 to the number of cards of stack sLibrary
      put the cDescription of card c of stack sLibrary into tDescription
      put the short name of card c of stack sLibrary into tName
      if "Revolution" is in tDescription or "Distribution Builder" is in tDescription then add 1 to tOld
      -- the patcher pads each note with spaces to keep its length
      put word 1 to -1 of the last paragraph of tDescription into tNote
      if tNote is noteCopied() then
         add 1 to tCopied
         check tName && "uses only the pictures its button is set to", others(c), empty
      else if tNote is noteKeep() then
         add 1 to tKeep
         check tName && "switches to pictures its custom properties name", others(c) is not empty, true
      else
         next repeat
      end if
      check tName && "has its pictures in Standard Images", missing(c), empty
   end repeat
   check "no note names Revolution or the Distribution Builder", tOld, empty
   check "the controls whose pictures the builder copies", tCopied, 7
   check "the controls that need their other pictures kept", tKeep, 8
end checkTheNotes

-- the two notes, as tools/branding/patch_stacks.py writes them
function noteCopied
   return "Its pictures are in the" && quote & "Standard Images" & quote && "library. When you build a standalone application, OXTB7 copies them into it for you."
end noteCopied

function noteKeep
   return "Its pictures are in the" && quote & "Standard Images" & quote && "library. A standalone gets only those its button is set to when it is built: put the others in your stack, with the same ids."
end noteKeep

-- the pictures a script of the card's button switches to that its button
-- is not set to: those a custom property names
function others pCard
   local tSet, tOthers
   repeat with k = 1 to the number of buttons of card pCard of stack sLibrary
      put the long id of button k of card pCard of stack sLibrary into tButton
      repeat for each item tProperty in kSetTo
         put true into tSet[the tProperty of tButton]
      end repeat
   end repeat
   repeat with k = 1 to the number of buttons of card pCard of stack sLibrary
      put the long id of button k of card pCard of stack sLibrary into tButton
      if the script of tButton is empty then next repeat
      repeat for each line tKey in the customKeys of tButton
         if "icon" is not in tKey then next repeat
         if ("the" && tKey && "of me") is not in the script of tButton then next repeat
         put the tKey of tButton into tIcon
         if tIcon is an integer and tIcon > 0 and not tSet[tIcon] then put tIcon & return after tOthers
      end repeat
   end repeat
   return tOthers
end others

-- the pictures of the card's buttons, set or named, that Standard Images
-- does not hold
function missing pCard
   local tMissing
   repeat with k = 1 to the number of buttons of card pCard of stack sLibrary
      put the long id of button k of card pCard of stack sLibrary into tButton
      put empty into tIcons
      repeat for each item tProperty in kSetTo
         put the tProperty of tButton & return after tIcons
      end repeat
      repeat for each line tKey in the customKeys of tButton
         if "icon" is in tKey then put the tKey of tButton & return after tIcons
      end repeat
      repeat for each line tIcon in tIcons
         if tIcon is not an integer or tIcon is 0 then next repeat
         if not inStandardImages(tIcon) then put tIcon & return after tMissing
      end repeat
   end repeat
   return tMissing
end missing

function inStandardImages pIcon
   repeat with c = 1 to the number of cards of stack "revGeneralIcons"
      if there is an image id pIcon of card c of stack "revGeneralIcons" then return true
   end repeat
   return false
end inStandardImages
