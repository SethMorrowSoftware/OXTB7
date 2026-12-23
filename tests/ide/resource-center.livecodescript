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
-- Its Tutorials' and Sample Projects' pages offered their stacks (and some
-- a video or a PDF) as downloads from RunRev's servers, which are gone:
-- the download failed and it then tried to open the file it had not got.
-- The stacks that come with OXTB7 open from its Resources folder, a file
-- downloaded before opens as it did, and a page with neither offers no
-- button (oxtbResourceOffer, oxtbResourceFind). Its sample scripts' pages
-- explained the language as Revolution's ("Remember that in Revolution,
-- menus are implemented as buttons", "Transcript treats everything as
-- text"); they name OXTB7, the language or the engine, styles kept. The
-- Tutorials' articles are left as their authors wrote them. The samples'
-- push buttons and option menus, drawn with the system's face (dark while
-- the IDE is dark), took the stack's dark grey words; while the IDE is
-- dark they take its own light colour.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/resource-center.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut, sPrefs, sUserFolder

on startup
   try
      lock messages
      get the name of stack ($OXTB7_TOOLSET & "/libraries/oxtbhelp.livecodescript")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revresourcecenter.rev")
      unlock messages
      insert the script of me into back
      put specialFolderPath("temporary") & "/oxtb7-resource-center-" & the milliseconds into sUserFolder
      create folder sUserFolder
      checkTheMenu
      checkTheHeaderAndFooter
      checkTheCeilingSample
      checkTheSampleWords
      checkThePages
      checkTheFirstPage
      checkTheStacks
      checkTheOffers
      checkTheLaunch
      checkTheButtonWords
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

-- home's: the Resources folder beside the Toolset, and the user folder's
-- (a folder of the test's own)
function revEnvironmentResourcesPath pType
   local tFolder
   put $OXTB7_TOOLSET into tFolder
   set the itemDelimiter to slash
   put "Resources" into the last item of tFolder
   if pType is not empty then put slash & pType after tFolder
   return tFolder
end revEnvironmentResourcesPath

function revEnvironmentUserResourcesPath pType, pCreate
   local tFolder
   put sUserFolder & "/Resources" into tFolder
   if pType is not empty then put slash & pType after tFolder
   if pCreate and there is no folder tFolder then
      create folder sUserFolder & "/Resources"
      create folder tFolder
   end if
   if there is no folder tFolder then return empty
   return tFolder
end revEnvironmentUserResourcesPath

-- the documentation library's, which keeps the Resource Center's
-- preferences
function revDocumentationPrefGet pPref
   return sPrefs[pPref]
end revDocumentationPrefGet

command revDocumentationPrefSet pPref, pValue
   put pValue into sPrefs[pPref]
end revDocumentationPrefSet

command revDocumentationPrefSave
end revDocumentationPrefSave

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

-- The stack a page offers, by its tag (the file the page offered from
-- RunRev's servers): the ones that come with OXTB7 are in its Resources
command checkTheStacks
   local tLine, tFile
   set the itemDelimiter to tab
   check "six stacks come with OXTB7", the number of lines of value("oxtbResourceCenterStacks()", stack "oxtbHelp") is 6
   repeat for each line tLine in value("oxtbResourceCenterStacks()", stack "oxtbHelp")
      dispatch "oxtbResourceFind" to stack "oxtbHelp" with "stack", item 1 of tLine
      put the result into tFile
      check item 1 of tLine && "is the file that comes with OXTB7", \
            tFile is revEnvironmentResourcesPath(item 2 of tLine) and there is a file tFile
      check item 1 of tLine && "is there to open", \
            value("resourceAvailable(" & quote & "stack" & quote & "," & quote & item 1 of tLine & quote & ")", \
            stack "revResourceCenter") is true
   end repeat
   -- one that does not come with OXTB7: in the user folder, where the
   -- Resource Center downloaded it, while there is none
   dispatch "oxtbResourceFind" to stack "oxtbHelp" with "stack", "hangman.rev"
   check "a stack that does not come with OXTB7 is not found while there is no user folder", the result is empty
   check "and it is not there to open", \
         value("resourceAvailable(" & quote & "stack" & quote & "," & quote & "hangman.rev" & quote & ")", \
         stack "revResourceCenter") is false
   check "a script is always there to copy", \
         value("resourceAvailable(" & quote & "script" & quote & "," & quote & "Example" & quote & ")", \
         stack "revResourceCenter") is true
   check "and the User Guide", \
         value("resourceAvailable(" & quote & "pdf" & quote & "," & quote & "userguide" & quote & ")", \
         stack "revResourceCenter") is true
   get revEnvironmentUserResourcesPath("Tutorials", true)
   put "x" into URL ("binfile:" & sUserFolder & "/Resources/Tutorials/hangman.rev")
   dispatch "oxtbResourceFind" to stack "oxtbHelp" with "stack", "hangman.rev"
   check "one downloaded before is found where it was downloaded to", \
         the result is sUserFolder & "/Resources/Tutorials/hangman.rev"
   dispatch "oxtbResourceFind" to stack "oxtbHelp" with "pdf", "first_stack_part_one.pdf"
   check "a PDF is looked for where it was downloaded to", \
         the result is empty or the result is sUserFolder & "/Resources/Video Tutorials/first_stack_part_one.pdf"
   dispatch "oxtbResourceFind" to stack "oxtbHelp" with "other", "x.rev"
   check "no file for another type", the result is empty
end checkTheStacks

-- What the page shows: the type and label of each of its two actions
function pageActions pCard
   local tActions, tOut
   lock messages
   go card pCard of stack "revResourceCenter"
   unlock messages
   send "actionUpdate" to stack "revResourceCenter"
   put the long id of group "Actions" of card pCard of stack "revResourceCenter" into tActions
   repeat for each item tSide in "Left,Right"
      if the visible of group tSide of tActions then
         put the text of field "Label" of group tSide of tActions & "|" after tOut
      else
         put "none|" after tOut
      end if
   end repeat
   return tOut
end pageActions

-- Every page offers what it can open, and none a download
command checkTheOffers
   local tStack, tActions, tDownloads, tError
   put the long id of stack "revResourceCenter" into tStack
   try
      repeat for each item tCard in "InternetChat,SimpleCalculator,VideoCapture,Bouncy"
         check "Sample Projects:" && tCard && "launches its stack and offers no video", \
               pageActions(tCard) is "none|Launch Stack|"
      end repeat
      check "the Browser Sampler tutorial launches its stack", pageActions("BrowserSampler") is "none|Launch Stack|"
      check "the SQLite tutorial launches its stack", pageActions("SQLite") is "none|Launch Stack|"
      check "a tutorial whose stack was downloaded before launches it", pageActions("Hangman") is "none|Launch Stack|"
      delete file sUserFolder & "/Resources/Tutorials/hangman.rev"
      check "a tutorial whose stack is gone offers nothing", pageActions("Hangman") is "none|none|"
      check "a sample script offers its script to copy", pageActions("SortingAList") is "none|Copy Script|"
      check "Display Hello World offers its script", pageActions(the short name of card id 91444 of tStack) is "none|Copy Script|"
      repeat with i = 1 to the number of cards of tStack
         if the short name of card i of tStack is "Video Viewer" then next repeat
         if "Download" is in pageActions(the short name of card i of tStack) then
            put the short name of card i of tStack & " " after tDownloads
         end if
      end repeat
   catch tError
   end try
   check "the pages show their actions without an error", tError is empty
   if tError is not empty then put "  " & line 1 of tError & return after sOut
   check "no page offers a download", tDownloads is empty
   if tDownloads is not empty then put "  " & tDownloads & return after sOut
end checkTheOffers

-- Launch Stack opens the file that comes with OXTB7
command checkTheLaunch
   local tFile, tError, tOpened
   put revEnvironmentResourcesPath("Sample Projects/Simple Calculator.rev") into tFile
   try
      lock messages
      send "resourceLaunch" && quote & "stack" & quote & "," && quote & "simple_calculator.rev" & quote to stack "revResourceCenter"
      unlock messages
   catch tError
      unlock messages
   end try
   check "Launch Stack runs without an error", tError is empty
   if tError is not empty then put "  " & line 1 of tError & return after sOut
   repeat for each line tStack in the openStacks
      if the effective filename of stack tStack is tFile then put tStack into tOpened
   end repeat
   check "and opens the Simple Calculator that comes with OXTB7", tOpened is not empty
   if tOpened is not empty then close stack tOpened
end checkTheLaunch

-- A page's words (its group "mainContent"), and the field of them that
-- has pWords
function pageText pCard
   local tGroup, tText
   put the long id of group "mainContent" of card pCard of stack "revResourceCenter" into tGroup
   repeat with f = 1 to the number of fields of tGroup
      put the text of field f of tGroup & return after tText
   end repeat
   return tText
end pageText

function pageField pCard, pWords
   local tGroup
   put the long id of group "mainContent" of card pCard of stack "revResourceCenter" into tGroup
   repeat with f = 1 to the number of fields of tGroup
      if pWords is in the text of field f of tGroup then return the long id of field f of tGroup
   end repeat
   return empty
end pageField

-- pText as an expression that value() reads back as pText
function literal pText
   replace quote with quote & " & quote & " & quote in pText
   replace return with quote & " & return & " & quote in pText
   return quote & pText & quote
end literal

function tagCount pHtml
   local tCount
   repeat for each char tChar in pHtml
      if tChar is "<" then add 1 to tCount
   end repeat
   return tCount
end tagCount

-- The sample scripts' words, as oxtbResourceCenterSetup leaves them
command checkTheSampleWords
   local tStack, tField, tBefore, tAfter, tText, tError, tWrong, tHello
   put the long id of stack "revResourceCenter" into tStack
   -- the phrases
   check "a Revolution message is a built-in one", \
         value("oxtbResourceCenterSampleText(" & quote & "is a Revolution message rather" & quote & ")", stack "oxtbHelp") \
         is "is a built-in message rather"
   check "the Revolution engine is the engine", \
         value("oxtbResourceCenterSampleText(" & quote & "The Revolution engine must" & quote & ")", stack "oxtbHelp") \
         is "The engine must"
   check "Transcript is OXTB7", \
         value("oxtbResourceCenterSampleText(" & quote & "Transcript treats everything as text" & quote & ")", stack "oxtbHelp") \
         is "OXTB7 treats everything as text"
   check "the Revolution mailing list keeps its name", \
         value("oxtbResourceCenterSampleText(" & quote & "on the Revolution mailing list with Revolution" & quote & ")", stack "oxtbHelp") \
         is "on the Revolution mailing list with OXTB7"
   -- a page's words, before and after: only the phrases change, and the
   -- page's styles are kept
   put pageField("Textmenu:populatingwithcontent", "Remember that in Revolution, menus") into tField
   check "a page said: Remember that in Revolution", tField is not empty
   if tField is not empty then put the htmlText of tField into tBefore
   try
      dispatch "oxtbResourceCenterSetup" to stack "oxtbHelp"
      -- a second time changes nothing more
      dispatch "oxtbResourceCenterSetup" to stack "oxtbHelp"
   catch tError
   end try
   check "the sample scripts' words are set without an error", tError is empty
   if tError is not empty then put "  " & line 1 of tError & return after sOut
   if tField is not empty then put the htmlText of tField into tAfter
   check "it says: Remember that in OXTB7, menus are implemented as buttons", \
         "Remember that in OXTB7, menus are implemented as buttons" is in the text of tField
   check "only the phrases change", tAfter is value("oxtbResourceCenterSampleText(" & literal(tBefore) & ")", stack "oxtbHelp") \
         and tAfter is not tBefore
   check "its styles are kept", tagCount(tAfter) is tagCount(tBefore) and tagCount(tBefore) > 2
   put the short name of card id 91444 of tStack into tHello
   check "Display Hello World's page: OXTB7 sends a mouseUp message", "OXTB7 sends a mouseUp message" is in pageText(tHello)
   check "a page says: The engine must receive the keyDown message", \
         "The engine must receive the keyDown message" is in pageText("Limitingthenumberofcharactersduringdataentry")
   check "a page says: OXTB7 treats everything as text", \
         "OXTB7 treats everything as text" is in pageText("Printingallthefieldsonacard")
   -- no sample script page names Revolution, but its mailing list, or
   -- Transcript
   repeat with tCard = 1 to the number of cards of tStack
      if not value("oxtbResourceCenterSamplePage(the long id of card" && tCard && "of stack" && quote & "revResourceCenter" & quote & ")", stack "oxtbHelp") then next repeat
      put pageText(the short name of card tCard of tStack) into tText
      replace "Revolution mailing list" with empty in tText
      if "Revolution" is in tText or "Transcript" is in tText then put the short name of card tCard of tStack & " " after tWrong
   end repeat
   check "no sample script's page names Revolution or Transcript", tWrong is empty
   if tWrong is not empty then put "  " & tWrong & return after sOut
   check "a page keeps the Revolution mailing list", "the Revolution mailing list" is in pageText("Displayingacountdown(blocking)")
   check "the sample pages are found", \
         value("oxtbResourceCenterSamplePage(the long id of card id 91444 of stack" && quote & "revResourceCenter" & quote & ")", stack "oxtbHelp") \
         and not value("oxtbResourceCenterSamplePage(the long id of card" && quote & "Arrays" & quote && "of stack" && quote & "revResourceCenter" & quote & ")", stack "oxtbHelp")
   -- a tutorial is an article, left as it was written
   check "a tutorial's article is left as it was written", "Runtime Revolution" is in pageText("Arrays")
end checkTheSampleWords

-- The samples' buttons: the system's face, and words that read on it
command checkTheButtonWords
   local tStack, tSaved, tFaced, tWrong, tError, tToolbar
   put the long id of stack "revResourceCenter" into tStack
   -- none is saved with a colour of its own
   repeat with c = 1 to the number of cards of tStack
      if there is not a group "Example" of card c of tStack then next repeat
      repeat with b = 1 to the number of buttons of group "Example" of card c of tStack
         if value("oxtbResourceCenterFaced(the long id of button" && b && "of group" && quote & "Example" & quote \
               && "of card" && c && "of stack" && quote & "revResourceCenter" & quote & ")", stack "oxtbHelp") then
            add 1 to tFaced
         end if
      end repeat
   end repeat
   check "the samples have push buttons and option menus", tFaced > 40
   -- the IDE dark: an oxtbToolbar that says so (the IDE's own asks the
   -- system)
   create invisible stack "oxtbToolbar"
   put it into tToolbar
   set the script of tToolbar to "function oxtbIdeDark" & return & "return true" & return & "end oxtbIdeDark"
   try
      dispatch "oxtbResourceCenterSetup" to stack "oxtbHelp"
   catch tError
   end try
   check "the buttons' words are set without an error", tError is empty
   check "while the IDE is dark, Populate Menu's words are light", \
         isLight(the effective foregroundColor of button "Populate Menu..." of group "Example" of card "Textmenu:populatingwithcontent" of tStack)
   repeat with c = 1 to the number of cards of tStack
      if there is not a group "Example" of card c of tStack then next repeat
      repeat with b = 1 to the number of buttons of group "Example" of card c of tStack
         if value("oxtbResourceCenterFaced(the long id of button" && b && "of group" && quote & "Example" & quote \
               && "of card" && c && "of stack" && quote & "revResourceCenter" & quote & ")", stack "oxtbHelp") then
            if not isLight(the effective foregroundColor of button b of group "Example" of card c of tStack) then
               put the short name of card c of tStack & " " after tWrong
            end if
         end if
      end repeat
   end repeat
   check "and every push button's and option menu's", tWrong is empty
   -- a check box is drawn on its page's light example, not on a face
   put empty into tWrong
   put 0 into tFaced
   repeat with c = 1 to the number of cards of tStack
      if there is not a group "Example" of card c of tStack then next repeat
      repeat with b = 1 to the number of buttons of group "Example" of card c of tStack
         if the style of button b of group "Example" of card c of tStack is "checkbox" then
            add 1 to tFaced
            if the effective foregroundColor of button b of group "Example" of card c of tStack is not "34,34,34" then
               put the short name of card c of tStack & " " after tWrong
            end if
         end if
      end repeat
   end repeat
   check "the samples' check boxes keep the page's dark grey", tFaced > 0 and tWrong is empty
   -- the IDE dark in the Dark look, as on Windows and macOS: a button's
   -- face is the page's white, so its words are the page's dark grey
   local tLook
   put the lookAndFeel into tLook
   set the lookAndFeel to "Dark"
   dispatch "oxtbResourceCenterSetup" to stack "oxtbHelp"
   check "in the Dark look, Populate Menu's words are the page's dark grey", \
         the foregroundColor of button "Populate Menu..." of group "Example" of card "Textmenu:populatingwithcontent" of tStack is "34,34,34"
   put empty into tWrong
   repeat with c = 1 to the number of cards of tStack
      if there is not a group "Example" of card c of tStack then next repeat
      repeat with b = 1 to the number of buttons of group "Example" of card c of tStack
         if value("oxtbResourceCenterFaced(the long id of button" && b && "of group" && quote & "Example" & quote \
               && "of card" && c && "of stack" && quote & "revResourceCenter" & quote & ")", stack "oxtbHelp") then
            if isLight(the effective foregroundColor of button b of group "Example" of card c of tStack) then
               put the short name of card c of tStack & " " after tWrong
            end if
         end if
      end repeat
   end repeat
   check "and so are every push button's and option menu's", tWrong is empty
   set the lookAndFeel to tLook
   -- light again
   set the script of tToolbar to "function oxtbIdeDark" & return & "return false" & return & "end oxtbIdeDark"
   dispatch "oxtbResourceCenterSetup" to stack "oxtbHelp"
   check "while the IDE is light, they take the page's dark grey, as before", \
         the foregroundColor of button "Populate Menu..." of group "Example" of card "Textmenu:populatingwithcontent" of tStack is empty \
         and the effective foregroundColor of button "Populate Menu..." of group "Example" of card "Textmenu:populatingwithcontent" of tStack is "34,34,34"
   delete stack "oxtbToolbar"
end checkTheButtonWords

function isLight pColour
   if the number of items of pColour is not 3 then return false
   return (item 1 of pColour * 299 + item 2 of pColour * 587 + item 3 of pColour * 114) / 1000 >= 160
end isLight
