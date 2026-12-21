script "oxtb7DarkWordsTest"
-- IDE windows that set their own words black, in a dark IDE. Edit >
-- Replicate..., the window a script error opens with Script Debug Mode
-- off and the Inspector's Change Case... drew black words on the dark
-- window of a dark desktop theme. As each opens while the IDE is dark,
-- the front script (oxtbDarkStackWords in revfrontscriptlibrary) empties
-- its foregroundColor, so it takes the theme's; in a light IDE, and in
-- every other stack, a user's of the same name too, the words are as
-- they were saved. The pictures of Replicate and the error window in
-- tools/ci/ui-tour.livecodescript show them, light and dark.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/dark-words.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut

on startup
   try
      lock messages
      get the name of stack ($OXTB7_TOOLSET & "/libraries/revfrontscriptlibrary.livecodescript")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revreplicate.rev")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/reverrordisplay.rev")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revpalette.rev")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revrulersh.rev")
      unlock messages
      insert the script of me into back
      checkTheStacks
      checkOtherStacks
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

-- Home's, which the front script asks where the Toolset is
function revEnvironmentToolsetPath
   return $OXTB7_TOOLSET
end revEnvironmentToolsetPath

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check

command darkWords pTarget, pDark
   dispatch "oxtbDarkStackWords" to stack "revfrontscriptlibrary" with pTarget, pDark
end darkWords

command checkTheStacks
   local tStack, tSaved
   repeat for each item tStack in "revReplicate,revErrorDisplay,revChangeCase"
      put the foregroundColor of stack tStack into tSaved
      check tStack & ": saved with black words", tSaved is "Black" or tSaved is "0,0,0", true
      darkWords the long id of card 1 of stack tStack, false
      check tStack & ": light, its words are as saved", the foregroundColor of stack tStack, tSaved
      darkWords the long id of card 1 of stack tStack, true
      check tStack & ": dark, its words are the theme's", the foregroundColor of stack tStack, empty
      -- a stack's file is not changed
      set the foregroundColor of stack tStack to tSaved
   end repeat
end checkTheStacks

command checkOtherStacks
   local tSaved
   -- the horizontal ruler sets black words and is drawn on a white picture
   put the foregroundColor of stack "revRulersH" into tSaved
   darkWords the long id of card 1 of stack "revRulersH", true
   check "the ruler keeps its black", the foregroundColor of stack "revRulersH", tSaved
   -- a user's stack of the same name, not in the Toolset
   lock messages
   create stack "revReplicate Look-alike"
   set the name of it to "revReplicateUser"
   set the foregroundColor of stack "revReplicateUser" to "black"
   unlock messages
   darkWords the long id of card 1 of stack "revReplicateUser", true
   check "a user's stack keeps its black", the foregroundColor of stack "revReplicateUser", "black"
end checkOtherStacks
