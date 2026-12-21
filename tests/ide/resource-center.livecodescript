script "oxtb7ResourceCenterTest"
-- The Resource Center, OXTB7's own: Help > Resource Center opens it (OXT
-- Lite 7's Help menu had left it out), its banner and footer are drawn by
-- tools/branding/draw_branding.py in place of LiveCode's logo and green,
-- and its updateHeaderFooter puts its title at the top right. Before, it
-- put the footer there and left the title where the stack was saved, cut
-- off by the window's right edge until the window was resized. Its Getting
-- Started and User Guide pages said "Please visit our Lessons Portal" and
-- linked lessons.runrev.com, which is gone; oxtbResourceCenterSetup, which
-- its preOpenStack sends, gives them OXTB7's words, and the pictures link
-- www.openxtalk.org. On a first start, with no page kept, it opened on the
-- card the stack was saved on, a sample script about Revolution, with
-- Sample Projects hilited in its list; oxtbResourceCenterSetup now opens
-- it on Getting Started, hilited. Its words took the IDE's text colour,
-- light grey on its light list and white on its white pages while the
-- IDE is dark; they are dark grey.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/resource-center.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut, sPrefs

on startup
   try
      lock messages
      get the name of stack ($OXTB7_TOOLSET & "/libraries/oxtbhelp.livecodescript")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revresourcecenter.rev")
      unlock messages
      insert the script of me into back
      checkTheMenu
      checkTheHeaderAndFooter
      checkTheCeilingSample
      checkThePages
      checkTheFirstPage
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

-- revCore's: the IDE's pictures
function ideCoreFolderPath pFolder, pFile
   return $OXTB7_TOOLSET & "/resources/community/ideSkin/" & pFile
end ideCoreFolderPath

function revEnvironmentToolsetPath
   return $OXTB7_TOOLSET
end revEnvironmentToolsetPath

-- the documentation library's, which keeps the Resource Center's
-- preferences
function revDocumentationPrefGet pPref
   return sPrefs[pPref]
end revDocumentationPrefGet

command revDocumentationPrefSet pPref, pValue
   put pValue into sPrefs[pPref]
end revDocumentationPrefSet

command check pWhat, pOk
   if pOk is true then
      put "PASS" && pWhat & return after sOut
   else
      put "FAIL" && pWhat & return after sOut
   end if
end check

command checkTheMenu
   local tMenu
   put value("oxtbHelpMenu()", stack "oxtbHelp") into tMenu
   check "the Help menu has Resource Center", lineOffset("Resource Center/|Resource Center", tMenu) > 0
   check "Resource Center opens the Resource Center", \
         value("oxtbHelpAction(" & quote & "Resource Center" & quote & ")", stack "oxtbHelp") is "command" & tab & "revIDEShowResourceCenter"
end checkTheMenu

-- updateHeaderFooter, as preOpenStack sends it: the banner at the top
-- left, the footer at the bottom, the title at the top right
command checkTheHeaderAndFooter
   local tError, tStack, tWidth, tHeight
   put the long id of stack "revResourceCenter" into tStack
   set the defaultStack to "revResourceCenter"
   set the rect of stack "revResourceCenter" to 100,100,800,600
   put the width of stack "revResourceCenter" into tWidth
   put the height of stack "revResourceCenter" into tHeight
   try
      lock messages
      send "updateHeaderFooter" to this card of stack "revResourceCenter"
      unlock messages
   catch tError
      unlock messages
   end try
   check "updateHeaderFooter runs without an error", tError is empty
   if tError is not empty then put "  " & line 1 of tError & return after sOut
   check "the banner is OXTB7's", the filename of image "topBanner" of this card of stack "revResourceCenter" \
         is $OXTB7_TOOLSET & "/resources/community/ideSkin/resource-center-top.png"
   check "the banner is at the top left", the topLeft of image "topBanner" of this card of stack "revResourceCenter" is "0,0"
   check "the footer is at the bottom", \
         the bottomRight of image "footer" of this card of stack "revResourceCenter" is tWidth & comma & tHeight
   check "the title is at the top right", \
         the topRight of image "topTitle" of this card of stack "revResourceCenter" is (tWidth - 10) & ",0"
   check "the title is in the window", the left of image "topTitle" of this card of stack "revResourceCenter" >= 0 \
         and the right of image "topTitle" of this card of stack "revResourceCenter" <= tWidth
   check "the banner and footer are whole pictures", \
         the formattedWidth of image "topBanner" of this card of stack "revResourceCenter" is 2000 \
         and the formattedWidth of image "footer" of this card of stack "revResourceCenter" is 2000
end checkTheHeaderAndFooter

-- the sample's button: its script compiles and its function rounds up
command checkTheCeilingSample
   local tButton, tScript
   put the long id of button "Ceiling" of card "RoundingANumberUpToACeiling" of stack "revResourceCenter" into tButton
   put the script of tButton into tScript
   set the script of tButton to tScript
   check "the sample's script compiles", the result is empty
   check "its function is roundUp", "function roundUp theNumber" is in tScript and "ceiling" is not in tScript
   check "roundUp(1.4) is 2", value("roundUp(1.4)", tButton) is 2
   check "roundUp(5) is 5", value("roundUp(5)", tButton) is 5
   check "roundUp(-3.6) is -3", value("roundUp(-3.6)", tButton) is -3
   check "it says so when it is no number", value("roundUp(" & quote & "x" & quote & ")", tButton) is "Error: not a number"
end checkTheCeilingSample

-- Getting Started and User Guide, as preOpenStack leaves them
command checkThePages
   local tError, tGetting, tGuide, tStack
   put the long id of stack "revResourceCenter" into tStack
   check "its preOpenStack gives the pages their words", \
         "dispatch" && quote & "oxtbResourceCenterSetup" & quote && "to stack" && quote & "oxtbHelp" & quote is in the script of stack "revResourceCenter"
   try
      dispatch "oxtbResourceCenterSetup" to stack "oxtbHelp"
   catch tError
   end try
   check "the pages' words are set without an error", tError is empty
   -- its pages and list are drawn light: its words dark grey, not the
   -- IDE's text colour, light while the IDE is dark
   check "its words are dark grey, light or dark", the textColor of tStack is "34,34,34"
   put the text of field id 563246 of card "GettingStarted" of tStack into tGetting
   put the text of field id 779515 of card "UserGuide" of tStack into tGuide
   check "Getting Started has OXTB7's words", \
         tGetting is value("oxtbResourceCenterWords(" & quote & "GettingStarted" & quote & ")", stack "oxtbHelp") \
         and "OpenXTalk" is in tGetting
   check "the User Guide page has OXTB7's words", \
         tGuide is value("oxtbResourceCenterWords(" & quote & "UserGuide" & quote & ")", stack "oxtbHelp") \
         and "OXTB7" is in tGuide
   repeat for each item tWord in "LiveCode,Revolution,RunRev,Lessons Portal"
      check "neither page says" && tWord, tWord is not in tGetting and tWord is not in tGuide
   end repeat
   -- the library has no words for a page it does not know
   check "no words for another page", value("oxtbResourceCenterWords(" & quote & "Other" & quote & ")", stack "oxtbHelp") is empty
end checkThePages

-- The page it opens on: Getting Started on a first start, hilited in its
-- list; the page and hilite a user left it on after that
command checkTheFirstPage
   local tError, tTree, tId
   put empty into sPrefs
   try
      dispatch "oxtbResourceCenterSetup" to stack "oxtbHelp"
   catch tError
   end try
   check "a first start runs without an error", tError is empty
   check "a first start opens on Getting Started", sPrefs["lastCard"] is "GettingStarted"
   check "there is such a card", there is a card "GettingStarted" of stack "revResourceCenter"
   -- the id the list gives Getting Started's branch (its setGettingStartedBranch)
   put the long id of group "Tree" of card "GettingStarted" of stack "revResourceCenter" into tTree
   put value("branchCreateId(" & quote & "0" & quote & " & return & " & quote & "false" & quote & " & return & " \
         & quote & "Getting Started" & quote & " & return & 0 & return & empty)", tTree) into tId
   check "and hilites Getting Started in its list", sPrefs["resourceTree"] is tId and tId is not empty
   put "Arrays" into sPrefs["lastCard"]
   put "abc" & return & "def" & tab & "true" into sPrefs["resourceTree"]
   dispatch "oxtbResourceCenterSetup" to stack "oxtbHelp"
   check "after that it opens on the page it was left on", sPrefs["lastCard"] is "Arrays"
   check "with the list as it was left", sPrefs["resourceTree"] is "abc" & return & "def" & tab & "true"
   -- a list left with nothing hilited is left so too
   put empty into sPrefs["lastCard"]
   dispatch "oxtbResourceCenterSetup" to stack "oxtbHelp"
   check "a list kept with no page is left as it was", sPrefs["lastCard"] is empty
end checkTheFirstPage
