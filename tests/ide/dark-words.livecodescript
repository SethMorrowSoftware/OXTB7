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
-- The Message Box's Multiple Lines card fills its two fields white. As the
-- box opens while the IDE is dark, the front script (oxtbDarkMessageFields)
-- empties their backgroundColor, so they take the theme's; in a light IDE,
-- and in a user's stack of the same name, they are white as saved.
--
-- The script error window's list draws the line between its columns (its
-- vGrid) in its borderColor, saved as 220,220,220: a bright line in a
-- dark IDE. As the window opens while the IDE is dark, the front script
-- (oxtbDarkErrorGrid) makes it 64,64,64; in a light IDE, and in a user's
-- stack of the same name, it is as saved.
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
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revmessagebox.rev")
      unlock messages
      insert the script of me into back
      checkTheStacks
      checkOtherStacks
      checkTheMessageBox
      checkTheErrorGrid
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

command messageFields pTarget, pDark
   dispatch "oxtbDarkMessageFields" to stack "revfrontscriptlibrary" with pTarget, pDark
end messageFields

command checkTheMessageBox
   local tCard, tName
   put the long id of card "Multiple Lines" of stack "Message Box" into tCard
   repeat for each item tName in "Message Field,Results"
      check "the Message Box's" && tName && "is saved white", the backgroundColor of field tName of tCard, "255,255,255"
      check "and filled", the opaque of field tName of tCard, true
   end repeat
   messageFields the long id of stack "Message Box", false
   repeat for each item tName in "Message Field,Results"
      check "light, the" && tName && "is white as saved", the backgroundColor of field tName of tCard, "255,255,255"
   end repeat
   messageFields the long id of card 1 of stack "Message Box", true
   repeat for each item tName in "Message Field,Results"
      check "dark, the" && tName && "takes the theme's colour", the backgroundColor of field tName of tCard, empty
      check "and is still filled", the opaque of field tName of tCard, true
      -- a stack's file is not changed
      set the backgroundColor of field tName of tCard to "255,255,255"
   end repeat
   -- the Single Line card's fields, not filled, are left as they are
   check "the Single Line's field keeps its colour", the backgroundColor of field "Message Field" of card "Single Line" of stack "Message Box", "255,255,255"
   -- a user's stack of the same name, not in the Toolset
   local tUser
   lock messages
   set the name of stack "Message Box" to "oxtb7 Toolset Message Box"
   create stack "oxtbUserMessageBox"
   put the long id of it into tUser
   set the defaultStack to "oxtbUserMessageBox"
   create card "Multiple Lines"
   create field "Results"
   set the backgroundColor of field "Results" to "255,255,255"
   set the name of stack "oxtbUserMessageBox" to "Message Box"
   unlock messages
   check "the look-alike is named Message Box", the short name of stack "Message Box", "Message Box"
   messageFields the long id of card "Multiple Lines" of stack "Message Box", true
   check "a user's Message Box keeps its white", the backgroundColor of field "Results" of card "Multiple Lines" of stack "Message Box", "255,255,255"
end checkTheMessageBox

command errorGrid pTarget, pDark
   dispatch "oxtbDarkErrorGrid" to stack "revfrontscriptlibrary" with pTarget, pDark
end errorGrid

command checkTheErrorGrid
   local tField
   put the long id of field "Error" of card 1 of stack "revErrorDisplay" into tField
   check "the error list draws a line between its columns", the vGrid of tField, true
   check "in its borderColor, saved light grey", the borderColor of tField, "220,220,220"
   errorGrid the long id of stack "revErrorDisplay", false
   check "light, the line is as saved", the borderColor of tField, "220,220,220"
   errorGrid the long id of card 1 of stack "revErrorDisplay", true
   check "dark, the line is a dark grey", the borderColor of tField, "64,64,64"
   check "and its words are as before", the foregroundColor of tField, empty
   errorGrid the long id of stack "revErrorDisplay", true
   check "opened again, it stays dark grey", the borderColor of tField, "64,64,64"
   -- a stack's file is not changed
   set the borderColor of tField to "220,220,220"
   -- a colour the window was given since is left
   set the borderColor of tField to "red"
   errorGrid the long id of stack "revErrorDisplay", true
   check "another colour is left as it is", the borderColor of tField, "red"
   set the borderColor of tField to "220,220,220"
   -- a user's stack of the same name, not in the Toolset
   lock messages
   set the name of stack "revErrorDisplay" to "oxtb7 Toolset revErrorDisplay"
   create stack "oxtbUserErrorDisplay"
   set the defaultStack to "oxtbUserErrorDisplay"
   create field "Error"
   set the borderColor of field "Error" to "220,220,220"
   set the name of stack "oxtbUserErrorDisplay" to "revErrorDisplay"
   unlock messages
   errorGrid the long id of stack "revErrorDisplay", true
   check "a user's error window keeps its grey", the borderColor of field "Error" of card 1 of stack "revErrorDisplay", "220,220,220"
end checkTheErrorGrid
