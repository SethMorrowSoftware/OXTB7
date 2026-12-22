script "oxtb7DarkModeTest"
-- What the pictures of the IDE's windows in a dark desktop found, and the
-- fixes, run with the engine, light and then dark:
--
-- * The Script Editor painted its colours for a white field on its field's
--   dark background: navy, purple, dark green and black words on dark
--   grey. While the IDE is dark and no background colour is chosen in
--   Preferences, seForDark lightens each dark RGB colour of the scheme as
--   seColorizationInit builds it; black is light grey. Its "no
--   colorization" scheme, rebuilt in fewer bytes to make room, gives the
--   same lines as LiveCode 7.1.4's.
-- * The Start Center's wordmark had a dark "B" on the dark window:
--   revCore's ideCoreFolderPath gives logo-dark.png, with a light "B", for
--   logo.png while the IDE is dark.
-- * The Dictionary's list alternated grey with the navy of a selected row,
--   so that every other entry looked selected: oxtbDictionarySetup gives
--   its grid a grey a shade lighter while the IDE is dark, and the data
--   grid library's own colour (empty, as the stack was saved) while it is
--   light.
-- * The Dictionary's toolbar, footer and list header were light grey
--   gradients, the header's light words on them: oxtbDictionaryBars draws
--   them inverted (ink notSrcCopy) while the IDE is dark, and with srcCopy,
--   as they were saved, while it is light.
-- * The Script Editor's docs pane drew its links in the dark olive it was
--   saved with, unreadable on the dark pane: its metricsInit gives the
--   Script Editor's window light blue links while the IDE is dark, and
--   the olive while it is light. Its "Full Document" and "Launch
--   Documentation" buttons are wider, for Linux's and Windows' fonts.
-- * The Start Center's words but its titles were its card's mid grey on
--   the dark window: oxtbStartCenterWordsColour gives a light grey while
--   the IDE is dark.
-- * Preferences' Updates pane, on a first start (its four settings not
--   set yet), set a checkbox's hilite to empty: the error stopped the
--   card's preOpenCard and the pane did not open. One not set is false.
--
-- Dark is the desktop's: on Linux the engine asks gsettings, and this puts
-- one that answers "prefer-dark" (and then one that answers
-- "prefer-light") first on the PATH. Elsewhere the dark half is not run.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/dark-mode.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut, sPath, sFolder, sEditor

on startup
   put $PATH into sPath
   try
      lock messages
      get the name of stack ($OXTB7_TOOLSET & "/libraries/oxtbtoolbar.livecodescript")
      get the name of stack ($OXTB7_TOOLSET & "/libraries/oxtbhelp.livecodescript")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revscripteditor.rev")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revCore.livecode")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revdictionary.rev")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revpreferencesgui.rev")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/reverrordisplay.rev")
      get the name of stack ($OXTB7_TOOLSET & "/libraries/revcommonlibrary.livecodescript")
      unlock messages
      insert the script of me into back
      insert the script of stack "revcommonlibrary" into back
      checkTheUpdatesPane
      checkTheNoColorizationScheme
      checkTheDictionaryNotes
      if the platform is "Linux" then
         appearance "light"
         check "the desktop is light", the systemAppearance is "light"
         checkTheEditorColours false
         checkTheLogo false
         checkTheStartCenterWords false
         checkTheDictionary false
         checkTheDocsPane false
         checkTheErrorWords false
         appearance "dark"
         check "the desktop is dark", the systemAppearance is "dark"
         checkTheEditorColours true
         checkTheLogo true
         checkTheStartCenterWords true
         checkTheDictionary true
         checkTheDocsPane true
         checkTheErrorWords true
      end if
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put sPath into $PATH
   if sFolder is not empty then
      delete file (sFolder & "/gsettings")
      delete folder sFolder
   end if
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

command check pWhat, pOk
   if pOk is true then
      put "PASS" && pWhat & return after sOut
   else
      put "FAIL" && pWhat & return after sOut
   end if
end check

-- a gsettings first on the PATH that says the desktop prefers pLook; and
-- past the toolbar library's two seconds of keeping the last answer
command appearance pLook
   if sFolder is empty then
      put specialFolderPath("temporary") & "/oxtb7-dark-mode-" & the milliseconds into sFolder
      create folder sFolder
   end if
   put "#!/bin/sh" & return & "echo" && quote & "'prefer-" & pLook & "'" & quote & return \
         into URL ("binfile:" & sFolder & "/gsettings")
   get shell("chmod +x" && quote & sFolder & "/gsettings" & quote)
   put sFolder & ":" & sPath into $PATH
   wait 2100 milliseconds
end appearance

-- The script error window's words (oxtbErrorWords, which its preOpenCard
-- and revLineColors colour an error with): black, and dark grey once it is
-- older, while the desktop is light, as before; while it is dark, the
-- theme's words and a light grey, which read on its dark field
command checkTheErrorWords pDark
   local tCard
   put the long id of card 1 of stack "revErrorDisplay" into tCard
   if pDark then
      check "dark: a new error's words are the theme's", value("oxtbErrorWords(false)", tCard) is empty
      check "dark: an older error's words are light grey", value("oxtbErrorWords(true)", tCard) is "150,150,150"
   else
      check "light: a new error's words are black, as before", value("oxtbErrorWords(false)", tCard) is "black"
      check "light: an older error's words are dark grey, as before", value("oxtbErrorWords(true)", tCard) is "64,64,64"
   end if
end checkTheErrorWords

-- home.rev's, which ideCoreFolderPath reads
function revLicenseType
   return "community"
end revLicenseType

-- The Script Editor's own handlers, in a button of their own with two
-- that call them: its stack script, as the IDE has it
function editor
   if sEditor is empty then
      lock messages
      create stack "oxtb7 Dark Mode Test"
      set the defaultStack to "oxtb7 Dark Mode Test"
      create button "Editor"
      put the long id of button "Editor" of card 1 of stack "oxtb7 Dark Mode Test" into sEditor
      unlock messages
      set the script of sEditor to the script of stack "revNewScriptEditor" & return & \
            "function testScheme pScheme" & return & \
            "   local tArray" & return & \
            "   seColorizationLoadScheme pScheme, tArray" & return & \
            "   return tArray[" & quote & "colorization,config" & quote & "]" & return & \
            "end testScheme" & return & \
            "function testForDark pKey, pColour, pBackground" & return & \
            "   local tArray" & return & \
            "   put pColour into tArray[pKey]" & return & \
            "   put pColour into tArray[" & quote & "if attributes" & quote & "]" & return & \
            "   sePrefSet " & quote & "editor,backgroundcolor" & quote & ", pBackground" & return & \
            "   seForDark tArray" & return & \
            "   if tArray[" & quote & "if attributes" & quote & "] is not pColour then return " & quote & "attributes changed" & quote & return & \
            "   return tArray[pKey]" & return & \
            "end testForDark"
      check "the Script Editor's script compiles", the result is empty
   end if
   return sEditor
end editor

function forDark pKey, pColour, pBackground
   return value("testForDark(" & quote & pKey & quote & "," & quote & pColour & quote & "," & quote & pBackground & quote & ")", editor())
end forDark

-- LiveCode 7.1.4's "no colorization" scheme, line by line
command checkTheNoColorizationScheme
   local tExpected, tScheme
   repeat for each item tWord in "commands,properties,functions"
      put "group" && tWord && "none 0,0,0" & return after tExpected
   end repeat
   repeat for each item tWord in "error,singlecomment,multicomment,identifier,literal,number,keyword,operator"
      put "class" && tWord && "none 0,0,0" & return after tExpected
   end repeat
   repeat for each item tWord in "on,end,if,then,else,function,setprop,getprop,repeat,switch,try,catch,case,default,finally"
      put "keyword" && tWord && "none 0,0,0" & return after tExpected
   end repeat
   delete the last char of tExpected
   put value("testScheme(" & quote & "no colorization" & quote & ")", editor()) into tScheme
   check "no colorization gives 26 lines", the number of lines of tScheme is 26
   check "no colorization gives LiveCode 7.1.4's lines", tScheme is tExpected
   if tScheme is not tExpected then put "  " & tScheme & return after sOut
   check "the default scheme is as it was", \
         line 1 of value("testScheme(" & quote & "default" & quote & ")", editor()) is "group commands bold 127,127,0"
end checkTheNoColorizationScheme

command checkTheEditorColours pDark
   if not pDark then
      check "light: black stays black", forDark("if color", "0,0,0", empty) is "0,0,0"
      check "light: navy stays navy", forDark("commands color", "0,0,127", empty) is "0,0,127"
      exit checkTheEditorColours
   end if
   check "dark: black is light grey", forDark("if color", "0,0,0", empty) is "220,220,220"
   check "dark: blue is lighter", forDark("number color", "0,0,255", empty) is "153,153,255"
   check "dark: purple is lighter", forDark("functions color", "127,0,127", empty) is "204,153,204"
   check "dark: yellow, already light, stays", forDark("literal color", "255,255,0", empty) is "255,255,0"
   check "dark: a colour by name is left as it is", forDark("error color", "red", empty) is "red"
   check "dark: a colour in hex is left as it is", forDark("error color", "#000080", empty) is "#000080"
   check "dark: words that are no colour are left", forDark("if color", "0,0", empty) is "0,0"
   check "dark: with a background colour chosen, black stays black", \
         forDark("if color", "0,0,0", "255,255,255") is "0,0,0"
end checkTheEditorColours

-- The Start Center's words but its titles take its card's mid grey,
-- made for a white window, dim on the dark IDE's dark grey: oxtbhelp's
-- oxtbStartCenterWordsColour gives a light grey while the IDE is dark,
-- and the card's own grey while it is light
command checkTheStartCenterWords pDark
   local tColour
   put value("oxtbStartCenterWordsColour()", stack "oxtbHelp") into tColour
   if pDark then
      check "dark: the Start Center's words are light grey", tColour is "176,176,176"
   else
      check "light: the Start Center's words are its card's grey", tColour is "111,111,111"
   end if
end checkTheStartCenterWords

command checkTheLogo pDark
   local tHome, tPath, tSkin
   if there is not a stack "home" then
      lock messages
      create stack "home"
      set the filename of stack "home" to $OXTB7_TOOLSET & "/home.rev"
      unlock messages
   end if
   put $OXTB7_TOOLSET & "/resources/community/ideSkin/" into tSkin
   put value("ideCoreFolderPath(" & quote & "skin" & quote & "," & quote & "logo.png" & quote & ")", stack "revCore") into tPath
   if pDark then
      check "dark: the Start Center's wordmark is logo-dark.png", tPath is tSkin & "logo-dark.png"
      check "dark: which is there", there is a file tPath
   else
      check "light: the Start Center's wordmark is logo.png", tPath is tSkin & "logo.png"
   end if
   check "another picture is itself", \
         value("ideCoreFolderPath(" & quote & "skin" & quote & "," & quote & "logo@extra-high.png" & quote & ")", stack "revCore") \
         is tSkin & "logo@extra-high.png"
end checkTheLogo

command checkTheDictionary pDark
   local tGrid, tError
   put the long id of group "Grid" of card "Index" of stack "revDictionary" into tGrid
   lock messages
   try
      dispatch "oxtbDictionarySetup" to stack "oxtbHelp"
   catch tError
   end try
   unlock messages
   check "the Dictionary's setup runs without an error", tError is empty
   if pDark then
      check "dark: its alternate rows are a lighter grey", the dgProps["alternate row color"] of tGrid is "78,80,84"
   else
      check "light: its alternate rows are the library's, as it was saved", the dgProps["alternate row color"] of tGrid is empty
   end if
   checkTheDictionaryBars pDark
   checkTheDictionarySortedHeader pDark
end checkTheDictionary

-- its toolbar, footer and list header: inverted while the IDE is dark
command checkTheDictionaryBars pDark
   local tCard, tGrid, tInk, tWhat
   put the long id of card "Index" of stack "revDictionary" into tCard
   put the long id of group "Grid" of tCard into tGrid
   if pDark then
      put "notSrcCopy" into tInk
      put "dark: " into tWhat
   else
      put "srcCopy" into tInk
      put "light: " into tWhat
   end if
   check tWhat & "the Dictionary's toolbar is drawn with " & tInk, the ink of image "toolbar-backing" of tCard is tInk
   check tWhat & "its footer", the ink of image "Footbar" of tCard is tInk
   check tWhat & "its list's header", the ink of graphic "dgBackground" of group "dgHeaderMask" of tGrid is tInk
   -- a column's own gradient is coloured, not inverted (below)
   check tWhat & "the sorted column's header is drawn as it is", the ink of graphic "Background" of group "Keyword" of group "dgHeader" of tGrid is "srcCopy"
   check tWhat & "another column's", the ink of graphic "Background" of group "Syntax" of group "dgHeader" of tGrid is "srcCopy"
   check tWhat & "the header's words are not changed", the ink of field "HeaderLabel" of group "Keyword" of group "dgHeader" of tGrid is "srcCopy"
end checkTheDictionaryBars

-- The gradient under the label of the column the list is sorted by: the
-- grid's own, which it gives each column's header whenever it makes one
-- (as the window opens, after a search). A pale blue as saved; a dark
-- blue while the IDE is dark, so the white label reads on it; and one
-- that is neither is left alone
command checkTheDictionarySortedHeader pDark
   local tGrid, tWanted, tError
   put the long id of group "Grid" of card "Index" of stack "revDictionary" into tGrid
   if pDark then
      put "62,78,98" & return & "42,54,70" into tWanted
   else
      put "194,207,221" & return & "125,147,148" into tWanted
   end if
   check "the sorted column's gradient is the grid's for this look", the dgProps["header background hilite color"] of tGrid is tWanted
   -- someone's own gradient is kept
   lock messages
   set the dgProps["header background hilite color"] of tGrid to "1,2,3" & return & "4,5,6"
   try
      dispatch "oxtbDictionarySetup" to stack "oxtbHelp"
   catch tError
   end try
   check "a gradient that is not the Dictionary's is left", the dgProps["header background hilite color"] of tGrid is "1,2,3" & return & "4,5,6"
   set the dgProps["header background hilite color"] of tGrid to tWanted
   unlock messages
end checkTheDictionarySortedHeader

-- LiveCode's user notes under each Dictionary entry, kept on RunRev's
-- servers, which are gone: their viewer is hidden as the Dictionary opens
-- (its template and the copies made already), and its content groups hide
-- it in place of asking for an entry's notes
command checkTheDictionaryNotes
   local tCard, tGroup, tError
   lock messages
   put the long id of card "Index" of stack "revDictionary" into tCard
   put the long id of group "Content" of tCard into tGroup
   check "the Dictionary's notes viewer is saved visible", the visible of group "Comment Viewer" of card "Templates" of stack "revDictionary"
   check "its toolbar is saved drawn with srcCopy", the ink of image "toolbar-backing" of tCard is "srcCopy"
   check "and its list's header", the ink of graphic "dgBackground" of group "dgHeaderMask" of group "Grid" of tCard is "srcCopy"
   -- a copy under the Index card's entry, as its content group makes one
   dispatch "ensureCommentViewer" to tGroup
   check "its entry gets a copy of the notes viewer", there is a group "Comment Viewer" of tCard
   show group "Comment Viewer" of tCard
   try
      dispatch "oxtbDictionarySetup" to stack "oxtbHelp"
   catch tError
   end try
   check "the setup runs without an error", tError is empty
   check "the template is hidden", not the visible of group "Comment Viewer" of card "Templates" of stack "revDictionary"
   check "the copy made already is hidden", not the visible of group "Comment Viewer" of tCard
   -- an entry shown hides it, and does not ask for its notes
   show group "Comment Viewer" of tCard
   dispatch "update" to tGroup
   check "an entry shown hides the notes viewer", not the visible of group "Comment Viewer" of tCard
   show group "Comment Viewer" of tCard
   dispatch "refresh" to tGroup
   check "a refreshed entry hides it", not the visible of group "Comment Viewer" of tCard
   check "the update's lines are gone from the content groups", not (the script of tGroup contains "send" && quote & "update" & quote && "to group" && quote & "Comment Viewer")
   -- where the Dictionary keeps the entry shown is as before
   dispatch "setName" to tGroup with "answer"
   dispatch "getName" to tGroup
   check "the entry shown is kept in the viewer", the result is "answer"
   unlock messages
end checkTheDictionaryNotes

-- The Script Editor's docs pane, as a Script Editor's window has it, closed
-- and opened again: its metricsInit sets its window's link colour
command checkTheDocsPane pDark
   local tPane, tWindow, tError, tMain
   put the linkColor of stack "revNewScriptEditor" into tMain
   put the long id of group "Documentation" of group "Panes" of card "Main" of stack "revSETemplate" into tPane
   put the long id of stack "revSETemplate" into tWindow
   set the linkColor of tWindow to "1,2,3"
   lock messages
   try
      dispatch "paneCloseControl" to tPane
      dispatch "paneOpenControl" to tPane
   catch tError
   end try
   unlock messages
   check "the docs pane opens without an error", tError is empty
   if tError is not empty then put "  " & line 1 of tError & return after sOut
   if pDark then
      check "dark: its links are light blue", the linkColor of tWindow is "150,190,255"
   else
      check "light: its links are the olive it was saved with", the linkColor of tWindow is "58,64,43"
   end if
   check "the Full Document checkbox is 116 wide", the width of button "FullMode" of tPane is 116
   check "Launch Documentation is 132 wide", the width of button "LaunchDocs" of tPane is 132
   check "the main stack's links are left as they were", the linkColor of stack "revNewScriptEditor" is tMain
end checkTheDocsPane

-- The Updates pane's preOpenCard on a first start, with its four settings
-- not set. (It read them, and stopped on an error; it now hides the four
-- boxes, which only LiveCode's installer read: tests/ide/preferences)
command checkTheUpdatesPane
   local tError, tCard, tAll
   lock messages
   create stack "revPreferences"
   go card "Updates" of stack "revPreferencesGUI"
   set the defaultStack to "revPreferencesGUI"
   unlock messages
   put the long id of card "Updates" of stack "revPreferencesGUI" into tCard
   try
      send "preOpenCard" to tCard
   catch tError
   end try
   check "a first start's Updates pane opens without an error", tError is empty
   if tError is not empty then put "  " & line 1 of tError & return after sOut
   put true into tAll
   repeat for each item tName in "stable,maintainence,beta,development"
      if the visible of button ("Notify me of" && tName && "releases") of tCard then put false into tAll
   end repeat
   check "the four Notify me boxes are hidden", tAll
   check "Check For Updates shows", the visible of button "Check For Updates" of tCard
end checkTheUpdatesPane
