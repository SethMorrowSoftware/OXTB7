script "oxtb7ResourceCenterTest"
-- The Resource Center, OXTB7's own: Help > Resource Center opens it (OXT
-- Lite 7's Help menu had left it out), its banner and footer are drawn by
-- tools/branding/draw_branding.py in place of LiveCode's logo and green,
-- and its updateHeaderFooter puts its title at the top right. Before, it
-- put the footer there and left the title where the stack was saved, cut
-- off by the window's right edge until the window was resized.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/resource-center.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut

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
