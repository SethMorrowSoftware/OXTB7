script "oxtb7StartCenterTest"
-- The Start Center, OXTB7's own. OXT Lite 7's preOpenStack called
-- setStackTheme, which no library has: the error stopped the Start
-- Center before its card's preOpenCard, so it showed no logo, the recent
-- stacks of the machine it was saved on and "Show on startup" as saved.
-- Its eight links went to LiveCode's pages, which are gone, in LiveCode's
-- Community green. Now its preOpenStack sends oxtbStartCenterSetup to
-- libraries/oxtbhelp.livecodescript, which gives the links OXTB7's words
-- and pictures, its launchResource hands them to oxtbStartCenterLaunch,
-- and revCore's ideCoreEditionColour is the colour of the look chosen.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/start-center.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut, sLaunched, sCore

on startup
   try
      lock messages
      get the name of stack ($OXTB7_TOOLSET & "/libraries/oxtbhelp.livecodescript")
      get the name of stack ($OXTB7_TOOLSET & "/libraries/oxtbtoolbar.livecodescript")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revicons.rev")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revstartcenter.livecode")
      put the long id of stack ($OXTB7_TOOLSET & "/palettes/revCore.livecode") into sCore
      create stack "revPreferences"
      unlock messages
      insert the script of me into back
      checkTheLinks
      checkTheColours
      checkOpening
      checkTheWords
      checkThePictures
      checkTheTitles
      checkLaunching
      checkSamples
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

-- Home's and the IDE library's, which the Start Center uses
function revEnvironmentToolsetPath
   return $OXTB7_TOOLSET
end revEnvironmentToolsetPath

function revEnvironmentToolsPath
   set the itemDelimiter to slash
   return item 1 to -2 of $OXTB7_TOOLSET
end revEnvironmentToolsPath

function revEnvironmentDocumentationPath
   return revEnvironmentToolsPath() & "/Documentation"
end revEnvironmentDocumentationPath

function revEnvironmentResourcesPath pPath
   return revEnvironmentToolsPath() & "/Resources/" & pPath
end revEnvironmentResourcesPath

function revLicenseType
   return "community"
end revLicenseType

-- the recent stacks, "name<tab>path" a line
function revIDEGetRecentPathsAsList
   return "First.livecode" & tab & "/tmp/First.livecode" & return & "Second.oxtstack" & tab & "/tmp/Second.oxtstack"
end revIDEGetRecentPathsAsList

-- revCore's: its pictures' folder, and its colour, asked of revCore itself
function ideCoreFolderPath pFolder, pFile
   return $OXTB7_TOOLSET & "/resources/community/ideSkin/" & pFile
end ideCoreFolderPath

function ideCoreEditionColour
   return value("ideCoreEditionColour()", sCore)
end ideCoreEditionColour

-- launchResource's hand-off, caught on its way to the library
on oxtbStartCenterLaunch pName
   put pName into sLaunched
end oxtbStartCenterLaunch

command check pWhat, pOk
   if pOk is true then
      put "PASS" && pWhat & return after sOut
   else
      put "FAIL" && pWhat & return after sOut
   end if
end check

function links
   return value("oxtbStartCenterLinks()", stack "oxtbHelp")
end links

function sc pObject
   return pObject && "of card" && quote & "menu" & quote && "of stack" && quote & "revStartCenter" & quote
end sc

-- the eight links, each with its words, its picture and what it opens
command checkTheLinks
   local tLink, tNames, tAction
   set the itemDelimiter to tab
   check "there are eight links", the number of lines of links() is 8
   repeat for each line tLink in links()
      put item 1 of tLink & comma after tNames
      check "link" && item 1 of tLink && "has a group", there is a group (item 1 of tLink) of card "menu" of stack "revStartCenter"
      check "link" && item 1 of tLink && "has a title", item 2 of tLink is not empty
      put value("oxtbHelpAction(" & quote & item 5 of tLink & quote & ")", stack "oxtbHelp") into tAction
      check "link" && item 1 of tLink && "opens something", tAction is not empty
      check "link" && item 1 of tLink && "is no page of LiveCode's", tAction is not among the items of "livecode,runrev" \
            and "livecode.com" is not in tAction and "runrev" is not in tAction
      if item 1 of tAction is "url" then
         check "link" && item 1 of tLink && "is https", item 2 of tAction begins with "https://"
      end if
      set the itemDelimiter to tab
   end repeat
   check "the links are the Start Center's eight", \
         tNames is "intro_video,beginners_guide,first_app,university,tutorials,sample_stacks,forum,dictionary,"
end checkTheLinks

-- revCore's ideCoreEditionColour: the colour of each look
command checkTheColours
   local tLook, tWant
   -- each look and its colour; none chosen is the default look's
   put "beyond:124,58,237|beyond-green:53,138,81|green:53,138,81|beyond-orange:255,119,0|orange:255,119,0|classic:255,119,0|beyond-blue:47,111,214|blue:47,111,214|beyond-graphite:110,120,136|graphite:110,120,136|:53,138,81" into tWant
   set the itemDelimiter to "|"
   repeat for each item tLook in tWant
      set the cOxtbToolbarLook of stack "revPreferences" to char 1 to offset(":", tLook) - 1 of tLook
      check "the colour of look" && quote & char 1 to offset(":", tLook) - 1 of tLook & quote, \
            ideCoreEditionColour() is char offset(":", tLook) + 1 to -1 of tLook
   end repeat
   set the cOxtbToolbarLook of stack "revPreferences" to "beyond-green"
   check "revCore's colour is not LiveCode's green", ideCoreEditionColour() is not "173,208,54"
end checkTheColours

-- preOpenStack runs to its end (OXT Lite 7's stopped at setStackTheme)
-- and preOpenCard after it, as when the Start Center opens
command checkOpening
   local tError
   set the cStartPageShow of stack "revPreferences" to true
   set the defaultStack to "revStartCenter"
   try
      dispatch "preOpenStack" to stack "revStartCenter"
   catch tError
   end try
   check "preOpenStack runs without an error", tError is empty
   if tError is not empty then put "  " & line 1 of tError & return after sOut
   put empty into tError
   try
      dispatch "preOpenCard" to card "menu" of stack "revStartCenter"
   catch tError
   end try
   check "preOpenCard runs without an error", tError is empty
   if tError is not empty then put "  " & line 1 of tError & return after sOut
   check "the logo is OXTB7's, from this Toolset", \
         the filename of image "lc_logo" of card "menu" of stack "revStartCenter" is $OXTB7_TOOLSET & "/resources/community/ideSkin/logo.png"
   check "the recent stacks are this machine's", \
         field "recent_stacks" of card "menu" of stack "revStartCenter" is "First.livecode" & return & "Second.oxtstack"
   check "Show on startup is as chosen", the hilite of button "showOnStartup" of card "menu" of stack "revStartCenter"
   check "the pictures are the look's colour", \
         the backgroundColor of button "intro_video" of card "menu" of stack "revStartCenter" is "53,138,81"
end checkOpening

-- each link says what it opens; Getting Started's titles keep their style
command checkTheWords
   local tLink, tField, tText
   set the itemDelimiter to tab
   repeat for each line tLink in links()
      put item 1 of tLink && "label" into tField
      put field tField of card "menu" of stack "revStartCenter" into tText
      check "link" && item 1 of tLink && "shows its title", line 1 of tText is item 2 of tLink
      if item 3 of tLink is not empty then
         check "link" && item 1 of tLink && "shows its line", line 2 of tText is item 3 of tLink
         check "link" && item 1 of tLink && "keeps its bold title", \
               the textStyle of line 1 of field tField of card "menu" of stack "revStartCenter" is "bold"
      else
         check "link" && item 1 of tLink && "is one line", the number of lines of tText is 1
      end if
      check "link" && item 1 of tLink && "fits its field", fitsOnOneLine(the long id of field tField of card "menu" of stack "revStartCenter")
      set the itemDelimiter to tab
   end repeat
   put field "intro_video label" of card "menu" of stack "revStartCenter" & \
         field "university label" of card "menu" of stack "revStartCenter" & \
         field "sample_stacks label" of card "menu" of stack "revStartCenter" into tText
   check "no word of LiveCode's links is left", "LiveCode" is not in tText and "University" is not in tText \
         and "Sample Stacks" is not in tText
end checkTheWords

-- Every line of the field is no wider than the field
function fitsOnOneLine pField
   local tWrap, tFits
   put the dontWrap of pField into tWrap
   set the dontWrap of pField to true
   put the formattedWidth of pField <= the width of pField into tFits
   set the dontWrap of pField to tWrap
   return tFits
end fitsOnOneLine

-- each link's button shows its picture, from resources/startcenter
command checkThePictures
   local tLink, tIcon, tFile
   set the itemDelimiter to tab
   repeat for each line tLink in links()
      put the icon of button (item 1 of tLink) of card "menu" of stack "revStartCenter" into tIcon
      put $OXTB7_TOOLSET & "/resources/startcenter/" & item 4 of tLink & ".png" into tFile
      check "link" && item 1 of tLink && "has its picture's file", there is a file tFile
      check "link" && item 1 of tLink && "shows its picture", \
            there is an image id tIcon of stack "revIcons" and the filename of image id tIcon of stack "revIcons" is tFile
   end repeat
   -- made once: a second setup points at the same images
   put the number of images of card 1 of stack "revIcons" into tIcon
   dispatch "oxtbStartCenterSetup" to stack "oxtbHelp"
   check "a second setup makes no more pictures", the number of images of card 1 of stack "revIcons" is tIcon
end checkThePictures

-- the titles read on the light look
command checkTheTitles
   local tWant, tField
   put value("oxtbStartCenterTitleColour()", stack "oxtbHelp") into tWant
   check "the titles' colour is light or dark's", tWant is "100,116,139" or tWant is "192,192,192"
   repeat for each item tField in "projects title,getting started title,resources title,samples title"
      check "title" && quote & tField & quote && "is in it", the textColor of field tField of card "menu" of stack "revStartCenter" is tWant
   end repeat
   -- and the rest of its words: the card's grey as saved while the IDE is
   -- light, a light grey while it is dark
   put value("oxtbStartCenterWordsColour()", stack "oxtbHelp") into tWant
   check "its words' colour is light or dark's", (tWant is "111,111,111" and value("oxtbStartCenterTitleColour()", stack "oxtbHelp") is "100,116,139") \
         or (tWant is "176,176,176" and value("oxtbStartCenterTitleColour()", stack "oxtbHelp") is "192,192,192")
   check "its card's words are in it", the foregroundColor of card "menu" of stack "revStartCenter" is tWant
end checkTheTitles

-- a click on a link: launchResource hands it to the library
command checkLaunching
   local tLink
   -- caught here, in front of the library, before it opens anything
   insert the script of me into front
   set the itemDelimiter to tab
   repeat for each line tLink in links()
      put empty into sLaunched
      dispatch "launchResource" to card "menu" of stack "revStartCenter" with item 1 of tLink
      check "link" && item 1 of tLink && "is handed to the library", sLaunched is item 1 of tLink
   end repeat
   put empty into sLaunched
   dispatch "launchResource" to card "menu" of stack "revStartCenter" with "academies"
   check "a link it no longer has is handed on, and does nothing there", sLaunched is "academies" \
         and value("oxtbStartCenterLink(" & quote & "academies" & quote & ")", stack "oxtbHelp") is empty
   remove the script of me from front
end checkLaunching

-- a click on a sample: it opens from its own file, which came with the
-- IDE. LiveCode's launchResource first tried a download of it from
-- livecodeshare.runrev.com, which is gone, and opened the file only if
-- that failed; an address that answers with something that is not a
-- stack (here, as the screenshot tour found in the IDE, the sample's own
-- info.txt) left it opening nothing
command checkSamples
   local tGroup, tFile, tError, tOpened
   repeat with i = 1 to 4
      put the long id of group ("sample_" & i) of card "menu" of stack "revStartCenter" into tGroup
      put the sample_stack of tGroup into tFile
      check "sample" && i && "comes with the IDE", there is a file tFile and tFile begins with (revEnvironmentToolsPath() & "/Resources/Start Center/samples/")
      set the itemDelimiter to slash
      set the sample_download of tGroup to "file:" & item 1 to -2 of tFile & "/info.txt"
      set the itemDelimiter to comma
      put empty into tError
      try
         dispatch "launchResource" to card "menu" of stack "revStartCenter" with ("sample_" & i)
      catch tError
      end try
      put there is a stack tFile into tOpened
      if tOpened then put the mode of stack tFile > 0 into tOpened
      check "sample" && i && "opens from its own file", tOpened
      if not tOpened then put "  " & line 1 of tError & return after sOut
      if there is a stack tFile then
         lock messages
         delete stack tFile
         unlock messages
      end if
   end repeat
end checkSamples
