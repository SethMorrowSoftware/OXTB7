script "oxtb7HelpMenuTest"
-- The Help menu and the About box, OXTB7's own. The menu was OXT Lite 7's
-- cut of LiveCode 7.1.4's: Release Notes opened LiveCode 7.1.4's, the
-- About box said "About Revolution" and "(c) 2000-2010 RunRev Ltd.", and
-- no item began with "About", so on macOS the application menu's About
-- showed the system's plain panel. The menu is now built and answered by
-- libraries/oxtbhelp.livecodescript.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/help-menu.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS, FAIL or SKIP
--                    line for each check, then DONE

local sOut, sPicked, sNoDocumentation

on startup
   try
      lock messages
      get the name of stack ($OXTB7_TOOLSET & "/libraries/oxtbhelp.livecodescript")
      unlock messages
      insert the script of me into back
      checkTheMenu
      checkEachItem
      checkOldTags
      checkTheMenuBar
      checkTheAboutBox
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

-- Home's functions, which the library and the About box use
function revEnvironmentToolsetPath
   return $OXTB7_TOOLSET
end revEnvironmentToolsetPath

function revEnvironmentToolsPath
   set the itemDelimiter to slash
   return item 1 to -2 of $OXTB7_TOOLSET
end revEnvironmentToolsPath

function revEnvironmentDocumentationPath
   -- a copy whose Toolset came from Check for Updates, without the guide
   if sNoDocumentation then return revEnvironmentToolsPath() & "/No Such Documentation"
   return revEnvironmentToolsPath() & "/Documentation"
end revEnvironmentDocumentationPath

-- revCore's, for the About box's picture
function ideCoreFolderPath pFolder, pFile
   return $OXTB7_TOOLSET & "/resources/community/ideSkin/" & pFile
end ideCoreFolderPath

function revLicenseType
   return "community"
end revLicenseType

function helpMenu
   return value("oxtbHelpMenu()", stack "oxtbHelp")
end helpMenu

function helpAction pWhich
   return value("oxtbHelpAction(" & quote & pWhich & quote & ")", stack "oxtbHelp")
end helpAction

-- the tag of a menu line ("label/|tag"), or its label when it has none
function tagOf pLine
   set the itemDelimiter to "|"
   if the number of items of pLine > 1 then return item -1 of pLine
   set the itemDelimiter to "/"
   return item 1 of pLine
end tagOf

command checkTheMenu
   local tMenu, tLast
   put helpMenu() into tMenu
   put line -1 of tMenu into tLast
   -- the engine makes the Help menu's item that begins with "About" the
   -- application menu's About on macOS
   check "the last item is About OXTB7", tLast, "About OXTB7/|About"
   check "it is the only item that begins with About", the number of lines of tMenu - \
         the number of lines of filterAbout(tMenu), 1
   check "the menu begins with an item, not a line", line 1 of tMenu is not "-", true
   check "no two lines between items", "-" & return & "-" is in tMenu, false
   repeat for each item tLabel in "Start Center,Dictionary,User Guide,Resource Center,Forums,OXTB7 Website,Report a Bug,Release Notes,LiveCode 7.1.4 Release Notes,License"
      check "the menu has" && tLabel, lineOffset(tLabel & "/|", tMenu) > 0, true
   end repeat
   -- the updater's item, once, when the updater is there
   check "Check for Updates is in the menu once", countOf("Check for Updates/|oxtCheckForUpdates", tMenu), 1
   check "nothing leads to LiveCode Ltd's pages", "livecode.com" is in tMenu or "runrev" is in tMenu, false
end checkTheMenu

function filterAbout pMenu
   filter pMenu without "About*"
   return pMenu
end filterAbout

function countOf pLine, pText
   local tCount
   put 0 into tCount
   repeat for each line tLine in pText
      if tLine is pLine then add 1 to tCount
   end repeat
   return tCount
end countOf

-- every item does something, and what it opens is there
command checkEachItem
   local tAction, tTag
   set the itemDelimiter to tab
   repeat for each line tLine in helpMenu()
      if tLine is "-" then next repeat
      put tagOf(tLine) into tTag
      put helpAction(tTag) into tAction
      check tTag & ": does something", tAction is not empty, true
      switch item 1 of tAction
         case "document"
            check tTag & ": its file is in the package (" & item 2 of tAction & ")", there is a file (item 2 of tAction), true
            break
         case "url"
            check tTag & ": its page is https", item 2 of tAction begins with "https://", true
            check tTag & ": its page is not LiveCode Ltd's", "livecode.com" is in item 2 of tAction or "runrev" is in item 2 of tAction, false
            break
         case "command"
            check tTag & ": its command is the IDE's", item 2 of tAction begins with "revIDEShow", true
            break
      end switch
   end repeat
   check "Release Notes are OXTB7's", helpAction("Release Notes"), "url" & tab & "https://github.com/SethMorrowSoftware/OXTB7/releases"
   check "Report a Bug goes to OXTB7's issues", helpAction("Report a Bug"), "url" & tab & "https://github.com/SethMorrowSoftware/OXTB7/issues"
   check "About opens the About box", helpAction("About"), "about"
   checkTheUserGuide
end checkEachItem

-- User Guide opens OXTB7's own guide, a web page of the IDE's
-- documentation (tools/user_guide.py), not Revolution 4.5's PDF of 2010
command checkTheUserGuide
   local tFile, tPage
   put revEnvironmentDocumentationPath() & "/guide/index.html" into tFile
   check "User Guide opens OXTB7's guide", helpAction("User Guide"), "document" & tab & tFile
   check "the library names the same file", value("oxtbUserGuideFile()", stack "oxtbHelp"), tFile
   put URL ("binfile:" & tFile) into tPage
   check "the guide is a web page", tPage begins with "<!DOCTYPE html>", true
   check "it is OXTB7's", "<title>OXTB7 User Guide</title>" is in tPage, true
   check "it shows its pictures from beside it", "<img src=" & quote & "images/" is in tPage, true
   check "the pictures are in the package", there is a file (revEnvironmentDocumentationPath() & "/guide/images/toolbar.png"), true
   repeat for each item tWord in "RunRev,Revolution 4.5,livecode.com"
      check "it does not say" && tWord, tWord is in tPage, false
   end repeat
   -- the old guide stays, for the Resource Center's Launch PDF
   check "the 2010 guide is still there", there is a file (revEnvironmentDocumentationPath() & "/pdf/the IDE User Guide.pdf"), true
   -- a Toolset that Check for Updates brought, without the guide beside
   -- it, opens the guide on GitHub instead of saying it is missing
   put true into sNoDocumentation
   check "without the guide, it opens the guide on GitHub", helpAction("User Guide"), \
         "url" & tab & "https://github.com/SethMorrowSoftware/OXTB7/blob/main/ide/Tools/Documentation/guide/user-guide.md"
   put false into sNoDocumentation
end checkTheUserGuide

-- the tags of LiveCode 7.1.4's and OXT Lite 7's items still work when a
-- script picks them
command checkOldTags
   check "More Information... (OXT Lite 7) opens the About box", helpAction("More Information..."), "about"
   check "About LiveCode opens the About box", helpAction("About LiveCode"), "about"
   check "API opens the Dictionary", helpAction("API"), "command" & tab & "revIDEShowDictionary"
   check "License Agreement opens the licence", helpAction("License Agreement"), helpAction("License")
   check "Update (LiveCode 7.1.4) runs OXTB7's updater", helpAction("Update"), "updates"
   check "a submenu's choice counts by its first item", helpAction("Dictionary|anything"), helpAction("Dictionary")
   check "LiveCode Ltd's dead pages do nothing", helpAction("Buy") & helpAction("Relicense") & helpAction("Tutorials"), empty
end checkOldTags

-- revMenubar builds its Help menu from the library and hands it every choice
command checkTheMenuBar
   local tStack
   lock messages
   put the long id of stack ($OXTB7_TOOLSET & "/palettes/revmenubar.rev") into tStack
   unlock messages
   dispatch "buildHelpMenu" to group "revMenuBar" of card 1 of tStack
   check "the menu bar's Help menu is the library's", the text of button "Help" of group "revMenuBar" of card 1 of tStack, \
         helpMenu() & return
   -- the updater adds its item to a menu that has none, not to OXTB7's
   lock messages
   get the name of stack ($OXTB7_TOOLSET & "/updates/oxtUpdater.livecodescript")
   unlock messages
   insert the script of stack "oxtUpdater" into back
   dispatch "buildHelpMenu" to group "revMenuBar" of card 1 of tStack
   check "with the updater loaded, the menu is the same", the text of button "Help" of group "revMenuBar" of card 1 of tStack, \
         helpMenu() & return
   local tModified
   dispatch "revHookBuildObjectEditorMenu" to group "revMenuBar" of card 1 of tStack with "Help", "Dictionary" & return, tModified
   check "the updater still adds its item to another menu", "/|oxtCheckForUpdates" is in tModified, true
   remove the script of stack "oxtUpdater" from back
   -- a choice goes to the library (caught here before it does anything)
   insert the script of me into front
   put empty into sPicked
   send "menuPick" && quote & "About" & quote to button "Help" of group "revMenuBar" of card 1 of tStack
   check "About goes to the library", sPicked, "About"
   put empty into sPicked
   send "menuPick" && quote & "Release Notes" & quote to button "Help" of group "revMenuBar" of card 1 of tStack
   check "Release Notes goes to the library", sPicked, "Release Notes"
   remove the script of me from front
end checkTheMenuBar

on oxtbHelpMenuPick pWhich
   put pWhich into sPicked
end oxtbHelpMenuPick

command checkTheAboutBox
   local tCopyright, tField
   lock messages
   get the name of stack ($OXTB7_TOOLSET & "/home.rev")
   get the name of stack ($OXTB7_TOOLSET & "/libraries/revcommonlibrary.livecodescript")
   get the name of stack ($OXTB7_TOOLSET & "/palettes/revabout.rev")
   unlock messages
   start using stack "revcommonlibrary"
   set the defaultStack to "revAbout"
   dispatch "preOpenStack" to card 1 of stack "revAbout"
   dispatch "preOpenCard" to card 1 of stack "revAbout"
   dispatch "openCard" to card 1 of stack "revAbout"
   check "the About box is titled About OXTB7", the title of stack "revAbout", "About OXTB7"
   check "its edition line is OXTB7's", field "Edition" of stack "revAbout", "OpenXTalk Beyond 7"
   put field "Copyright" of stack "revAbout" into tCopyright
   check "its copyright line names the OXTB7 contributors", "OXTB7 contributors" is in tCopyright, true
   check "and LiveCode Ltd.", "LiveCode Ltd." is in tCopyright, true
   check "and no longer RunRev", "RunRev" is in tCopyright, false
   -- each line fits its field on one line (they wrap, and show only it)
   repeat for each item tField in "Edition,Copyright,displayData,Version"
      check tField & ": its line fits", fitsOnOneLine(the long id of field tField of stack "revAbout"), true
   end repeat
   check "the copyright line ends left of About | Legal", the right of field "Copyright" of stack "revAbout" <= \
         the left of field "displayData" of stack "revAbout", true
   check "the edition line is right of the logo", the left of field "Edition" of stack "revAbout" >= 255, true
   -- the hint to pause the credits (shown while the mouse is on them) is
   -- below the copyright line, not on it, and in the window
   put "Double-click to pause" into field "Pause" of stack "revAbout"
   check "the pause hint is below the copyright line", the top of field "Pause" of stack "revAbout" >= \
         the bottom of field "Copyright" of stack "revAbout", true
   check "and in the window", the bottom of field "Pause" of stack "revAbout" <= the height of stack "revAbout", true
   check "and fits", fitsOnOneLine(the long id of field "Pause" of stack "revAbout"), true
   put empty into field "Pause" of stack "revAbout"
   check "its text is about.txt, with the link to OXTB7", \
         "https://github.com/SethMorrowSoftware/OXTB7" is in field "Credits" of stack "revAbout", true
   check "its version line is this engine's", field "Version" of stack "revAbout", the version && "| Build" && the buildNumber
   -- About | Legal: the one shown in the colour of the look, not
   -- LiveCode's Community green
   check "About is in the look's colour", the textColor of char 1 to 5 of field "displayData" of stack "revAbout", \
         value("oxtbAccent()", stack "oxtbHelp")
   check "and not LiveCode's green", "135,183,43" is in the htmlText of field "displayData" of stack "revAbout", false
   checkTheLegalPage
end checkTheAboutBox

-- "Legal" (a click on the word sends its card loadText "legal") shows the
-- licences of the third-party code, all of them, down to the last line.
-- The file is over 3,000 lines, which makes the field higher than 32,767
-- pixels, the most a 16-bit number counts.
command checkTheLegalPage
   local tLicences, tHeight
   put URL ("file:" & revEnvironmentToolsPath() & "/Open Source Licenses.txt") into tLicences
   check "Open Source Licenses.txt is beside the IDE", the number of lines of tLicences > 3000, true
   dispatch "loadText" to card 1 of stack "revAbout" with "legal"
   check "Legal shows it whole", field "Credits" of stack "revAbout" is tLicences, true
   check "with OpenSSL's licence", "OpenSSL License (OpenSSL 3." is in field "Credits" of stack "revAbout", true
   if measureText("Words to measure", me) > 0 then
      -- (a field has a height to scroll only while its stack is open)
      lock messages
      go invisible stack "revAbout"
      put the formattedHeight of field "Credits" of stack "revAbout" into tHeight
      set the vScroll of field "Credits" of stack "revAbout" to tHeight
      check "it is higher than 32,767 pixels", tHeight > 32767, true
      check "and scrolls to its end", the vScroll of field "Credits" of stack "revAbout" > \
            tHeight - the height of field "Credits" of stack "revAbout" - 32, true
      set the vScroll of field "Credits" of stack "revAbout" to 0
      close stack "revAbout"
      unlock messages
   else
      -- with -ui the engine on Windows loads no fonts, and no line has a
      -- height (tools/ci/ide_checks.py takes a SKIP on Windows only)
      put "SKIP and scrolls to its end: this engine measures no text with -ui" & return after sOut
   end if
   dispatch "loadText" to card 1 of stack "revAbout" with "about"
   check "and About brings the credits back", \
         "https://github.com/SethMorrowSoftware/OXTB7" is in field "Credits" of stack "revAbout", true
end checkTheLegalPage

-- whether a field's text, unwrapped, is no wider than the field
function fitsOnOneLine pField
   local tWrap, tFits
   put the dontWrap of pField into tWrap
   set the dontWrap of pField to true
   put the formattedWidth of pField <= the width of pField into tFits
   set the dontWrap of pField to tWrap
   return tFits
end fitsOnOneLine

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check
