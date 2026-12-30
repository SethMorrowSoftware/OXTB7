script "oxtbUiTour"
-- Pictures of the IDE's own windows, light and dark, as a user sees them,
-- and a look at each for what a user would see wrong. Run in the real IDE
-- by tools/ci/ui_tour.py, which names this file on the IDE's command line:
-- the IDE opens it once it has started, as it opens a stack a user
-- double-clicks.
--
-- It waits for the IDE to finish starting, then opens its windows one by
-- one, as their menus do: the toolbar and its menus, the Tools palette,
-- the Start Center, the About box, the Dictionary, the Resource Center,
-- the Message Box, the Property Inspector (each section, for a button, a
-- field and an image of a stack of the user's, its card and the stack),
-- the Script Editor, the Application and Project Browsers, each pane of
-- Preferences, each card of the Standalone Settings, the Menu Builder,
-- Replicate, the script error window, Plugin Settings and each plugin
-- OXTB7 ships, the Icon chooser, the rulers, Find and Replace,
-- the Message Watcher, the Object and Image Libraries, and the answer and
-- ask dialogs. For each it
-- writes a picture of its card as the engine draws it (drawn offscreen, so
-- that no other window covers it) and looks through its controls:
--
--    BRAND  words of LiveCode's or OXT Lite's that a user reads in it:
--           its title, a button's label or menu, a field's text or a
--           tooltip, with "LiveCode", "Revolution", "RunRev", "Rev" as a
--           word, "OXT Lite" or "OpenXTalk Lite"
--    FIT    a control whose words do not fit: a button's label wider than
--           the button (or than the part of it a locked group it is in
--           shows), a field's line wider than the field that has no
--           scroll bar for it, or more lines than it shows; a check box
--           or radio button that cuts the bottoms of its words; what is
--           drawn of a control past the window's right or bottom edge, or
--           words before its left one; or two controls with words on each
--           other
--    READ   a list whose selected line's words do not read on its hilite:
--           in a picture of them, the pixels farthest in lightness from
--           the hilite's colour (the commonest) are less than
--           kReadContrast from it (dark grey words on a dark blue row)
--    ICON   a button that is a picture alone, with no words, whose picture
--           does not show on its window: in a picture of the card, the
--           pixels inside it farthest in lightness from the commonest
--           are less than kIconContrast from it (black arrows on dark grey)
--
-- ui_tour.py compares them with tools/ci/ui-tour-baseline.txt: one that is
-- not there fails the tour, so a window cannot take LiveCode's name back,
-- or cut its words, without someone seeing it.
--
-- Two windows are looked at for more than their words, as a picture would
-- not show what is wrong: the Dictionary's list (tourDictionaryList) and
-- the Script Editor's line numbers (tour_script_editor_lines).
--
-- A step still running after 20 seconds (a dialog it waits on) gets its
-- dialogs pictured and closed. Script errors in the IDE's windows go to
-- the log instead of a dialog.
--
-- Environment:
--    OXTB7_TOUR_OUT   the folder for the pictures (PNG)
--    OXTB7_TOUR_LOG   the file for the lines below
--    OXTB7_TOUR_ONLY  comma-separated steps to run (empty: all)
--    OXTB7_TOUR_WORK  a folder for the stack of the user's it makes
--
-- Lines:
--    STARTED
--    INFO <words>
--    ERROR <a script error, its lines joined with " | ">
--    SHOT <file> <tab> <stack> <tab> <title>
--    BRAND <shot> <tab> <control> <tab> <word> <tab> <the words around it>
--    FIT <shot> <tab> <control> <tab> <what does not fit>
--    READ <shot> <tab> <control> <tab> <how far its words are from the hilite>
--    ICON <shot> <tab> <control> <tab> <how far its picture is from what is behind it>
--    STEP <name> ok | STEP <name> FAILED <error>
--    DONE
-- The script leaves the IDE running; ui_tour.py ends it.

constant kSteps = "toolbar,menus,tools,start-center,samples,user-stacks,about,dictionary,resource-center,message-box,inspector,field-inspector,image-inspector,card-inspector,stack-inspector,script-editor,script-editor-lines,application-browser,project-browser-empty,project-browser,preferences,standalone-settings,menu-builder,replicate,error-display,plugin-settings,plugins,icon-chooser,rulers,screen-snapshot,find-and-replace,message-watcher,object-library,image-library,answer,ask,interface-size,preferences-reset"
-- the plugins OXTB7 ships (Plugins/), by the names the Development menu's
-- Plugins items have (tour_plugins)
constant kPlugins = "RegExBuilder,revExample,revNavigator,revSmartSave,revTabRuler,SmartProperties"
-- the stack of the user's that the Message Box, the inspector, the Script
-- Editor, the Standalone Settings and the Menu Builder are opened for.
-- Named as a user's first stack would be: the User Guide's pictures
-- (tools/user_guide.py) are the tour's
constant kSample = "My First Stack"
-- LiveCode's and OXT Lite's names, as a user reads them: each a word of
-- its own, in these letters ("livecode" in a file's name is not one)
constant kBrandWords = "LiveCode,Livecode,LIVECODE,Live Code,Revolution,RunRev,Runrev,runrev.com,livecode.com,livecode.org,OXT Lite,OXT-Lite,OpenXTalk Lite,OpenXTalk-Lite,OXTL,oxtl7,Rev"
-- the button styles whose label is drawn in the button's rect
constant kLabelStyles = "standard,default,rectangle,roundrect,shadow,transparent,opaque,checkbox,radioButton"
-- the stack a check box is copied to, to count the pixels of its words
-- (tourLabelInk); never shown, and deleted once each window is looked
-- through (tourDescentDone)
constant kDescent = "OXTB7 Tour Descent"

local sOut, sLog, sOnly, sWork, sStarted, sCount, sWatchdog, sStep, sSize
-- the controls with words of the card looked at, a line each: owner,
-- where its words are, name, and what of it is drawn (tourOverlapsIn)
local sWorded
-- a picture of the card looked at, for tourIconCheck: the shot it is of,
-- its imageData and its width (taken once a card, when a button needs it)
local sIconShot, sIconData, sIconWidth

on openStack
   if sStarted is not true then
      put true into sStarted
      put $OXTB7_TOUR_OUT into sOut
      put $OXTB7_TOUR_LOG into sLog
      put $OXTB7_TOUR_ONLY into sOnly
      put $OXTB7_TOUR_WORK into sWork
      put $OXTB7_TOUR_SIZE into sSize
      hide stack "oxtbUiTour"
      send "tourWhenStarted 0" to me in 1 second
   end if
   pass openStack
end openStack

-- Waits until the IDE has finished starting (home.rev sets the
-- cREVLaunching of stack "Home" while it opens its palettes), then a
-- little more for their deferred messages
on tourWhenStarted pTries
   local tLaunching
   put false into tLaunching
   if there is a stack "Home" then put the cREVLaunching of stack "Home" into tLaunching
   if tLaunching is true and pTries < 120 then
      send "tourWhenStarted" && pTries + 1 to me in 500 milliseconds
   else
      send "tourRun" to me in 2 seconds
   end if
end tourWhenStarted

on tourRun
   local tStep, tHandler, tError
   put 0 into sCount
   tourRecord "STARTED"
   tourRecord "INFO platform" && the platform && the systemVersion && the processor
   tourRecord "INFO version" && the version && the buildNumber
   tourRecord "INFO systemAppearance" && the systemAppearance
   tourRecord "INFO screenRect" && the screenRect
   tourRecord "INFO openStacks" && tourJoin(the openStacks)
   tourCatchErrors
   tourInterfaceSize
   repeat for each item tStep in kSteps
      if sOnly is not empty and tStep is not among the items of sOnly then next repeat
      put "tour_" & tStep into tHandler
      replace "-" with "_" in tHandler
      put tStep into sStep
      send "tourWatchdog" && quote & tStep & quote to me in 20 seconds
      put the result into sWatchdog
      try
         send tHandler to me
         tourRecord "STEP" && tStep && "ok"
      catch tError
         if tError is empty then put "(an error with no words)" into tError
         tourRecord "STEP" && tStep && "FAILED" && tourJoin(line 1 to 8 of tError)
      end try
      cancel sWatchdog
      tourCloseDialogs
   end repeat
   put empty into sStep
   tourDescentDone
   tourRecord "INFO openStacks at the end" && tourJoin(the openStacks)
   tourRecord "DONE"
end tourRun

-- With OXTB7_TOUR_SIZE (ui_tour.py --interface-size), every window
-- pictured at that Interface size, chosen as its menu chooses it (a
-- button of the tour's own stands for the menu); the interface-size step,
-- which starts from 100%, is left out then
command tourInterfaceSize
   local tDefault
   if sSize is empty then exit tourInterfaceSize
   if not value("oxtbInterfaceSizable()", stack "oxtbToolbar") then
      tourRecord "INFO interface size" && sSize & "%: not on this platform"
      exit tourInterfaceSize
   end if
   if there is not a button "tourSizeMenu" of card 1 of stack "oxtbUiTour" then
      put the defaultStack into tDefault
      set the defaultStack to "oxtbUiTour"
      create button "tourSizeMenu"
      set the defaultStack to tDefault
   end if
   dispatch "oxtbPrefsSizePicked" to stack "oxtbToolbar" with sSize & "%", the long id of button "tourSizeMenu" of card 1 of stack "oxtbUiTour"
   tourWait 3000
   tourRecord "INFO interface size" && sSize & "%: pixelScale" && the pixelScale & ", screenRect" && the screenRect
end tourInterfaceSize

-- Errors in the IDE's scripts go to the log, not to the IDE's error
-- dialog: a front script inserted last is the first to get errorDialog
command tourCatchErrors
   local tError, tDefault
   try
      put the defaultStack into tDefault
      set the defaultStack to "oxtbUiTour"
      lock messages
      create invisible button "oxtbUiTourErrors"
      set the script of it to "on errorDialog pError" & return & \
            "   dispatch " & quote & "tourScriptError" & quote & " to stack " & \
            quote & "oxtbUiTour" & quote & " with pError" & return & "end errorDialog"
      insert the script of it into front
      -- the field tourTextWidth measures words in
      create invisible field "oxtbUiTourMeasure"
      -- the image tourReadCheck reads a picture of a list's line with
      create invisible image "oxtbUiTourPicture"
      unlock messages
      set the defaultStack to tDefault
   catch tError
      unlock messages
      tourRecord "INFO catching errors:" && tourJoin(tError)
   end try
end tourCatchErrors

on tourScriptError pError
   tourRecord "ERROR" && sStep & ":" && tourJoin(line 1 to 8 of pError)
end tourScriptError

-- A step that waits on a dialog: the dialogs are pictured and closed, so
-- that the step, and the tour, go on
on tourWatchdog pStep
   tourRecord "INFO the step" && pStep && "still runs after 20 seconds; its dialogs are closed"
   tourCloseDialogs
end tourWatchdog

command tourCloseDialogs
   local tStack
   repeat for each line tStack in the openStacks
      if the mode of stack tStack >= 5 then
         tourRecord "INFO closing the dialog" && tStack && quote & the title of stack tStack & quote
         close stack tStack
      end if
   end repeat
end tourCloseDialogs

----------------------------------------------------------------
-- Steps

on tour_toolbar
   tourShot "revMenubar", "toolbar"
end tour_toolbar

-- Each menu of the toolbar's menu bar, built as a click builds it: its
-- items are read as words a user reads
on tour_menus
   local tGroup, tButton, tName, tText
   put the long id of group "revMenubar" of card 1 of stack "revMenubar" into tGroup
   repeat with i = 1 to the number of buttons of tGroup
      put the long id of button i of tGroup into tButton
      put the short name of tButton into tName
      try
         send "mouseDown 1" to tButton
      end try
      put the text of tButton into tText
      tourRecord "INFO menu" && tName & ":" && tourJoin(tText)
      tourBrandCheck "menu-" & tName, "menu" && quote & tName & quote, tText
   end repeat
end tour_menus

on tour_tools
   if the mode of stack "revTools" is 0 then palette "revTools"
   tourWait 300
   tourShot "revTools", "tools"
end tour_tools

on tour_start_center
   tourHelp "Start Center"
   tourShot "revStartCenter", "start-center"
   close stack "revStartCenter"
end tour_start_center

-- the Start Center's four samples, each opened as its button opens it
on tour_samples
   local tFile, tName
   tourHelp "Start Center"
   repeat with i = 1 to 4
      put the sample_stack of group ("sample_" & i) of card "menu" of stack "revStartCenter" into tFile
      dispatch "launchResource" to card "menu" of stack "revStartCenter" with ("sample_" & i)
      tourWait 1500
      if the mode of stack tFile is 0 then throw "the Start Center's sample" && i && "did not open"
      put the short name of stack tFile into tName
      -- named by the sample, as the order of the Start Center's is its
      -- folders' order on the disk
      tourShot tName, "samples-" & toLower(replaceText(tName, "[^A-Za-z0-9]+", "-"))
      close stack tName
   end repeat
   close stack "revStartCenter"
end tour_samples

-- Two stacks as a user makes them: a white one whose words have no
-- colour of their own, and one that sets its own colours (yellow words on
-- red). In a dark desktop the white one's words, check box and radio
-- button are drawn black (white on white is an INK), and each keeps the
-- colours it set
on tour_user_stacks
   local tDefault
   put the defaultStack into tDefault
   tourUserStack "oxtbUiTourWhite", "255,255,255", empty
   tourUserStack "oxtbUiTourOwn", "200,30,30", "255,255,0"
   set the defaultStack to tDefault
   tourShot "oxtbUiTourWhite", "user-stacks-white"
   tourShot "oxtbUiTourOwn", "user-stacks-own"
   if the backgroundColor of stack "oxtbUiTourWhite" is not "255,255,255" or the foregroundColor of stack "oxtbUiTourWhite" is not empty \
         or the backgroundColor of stack "oxtbUiTourOwn" is not "200,30,30" or the foregroundColor of stack "oxtbUiTourOwn" is not "255,255,0" then
      throw "a stack's own colours changed"
   end if
   delete stack "oxtbUiTourWhite"
   delete stack "oxtbUiTourOwn"
end tour_user_stacks

command tourUserStack pName, pBack, pFore
   create stack pName
   set the defaultStack to pName
   set the rect of stack pName to 700,120,1060,320
   set the backgroundColor of stack pName to pBack
   set the foregroundColor of stack pName to pFore
   create field "Words"
   set the rect of field "Words" to 20,20,340,50
   set the opaque of field "Words" to false
   set the showBorder of field "Words" to false
   put "The quick brown fox jumps over the lazy dog." into field "Words"
   -- (and in the white one a field with the theme's own fill: a stack
   -- that sets its words' colour sets it for what they are drawn on)
   if pFore is empty then
      create field "Box"
      set the rect of field "Box" to 20,60,340,90
      put "Words in a field of their own" into field "Box"
   end if
   create button "Check"
   set the style of button "Check" to "checkbox"
   set the rect of button "Check" to 20,100,340,124
   set the label of button "Check" to "A check box"
   create button "Radio"
   set the style of button "Radio" to "radioButton"
   set the rect of button "Radio" to 20,130,340,154
   set the label of button "Radio" to "A radio button"
   go stack pName
end tourUserStack

on tour_about
   tourHelp "About"
   tourShot "revAbout", "about"
   close stack "revAbout"
end tour_about

-- and an entry ("answer"), as a search for it and a click in its list
-- show one
on tour_dictionary
   local tCard, tGrid, tData, tParts
   tourHelp "Dictionary"
   tourWait 1500
   tourShot "revDictionary", "dictionary"
   tourDictionaryList
   put tourDictionaryParts() into tParts
   put the long id of card "Index" of stack "revDictionary" into tCard
   put the long id of group "Grid" of tCard into tGrid
   put "answer" into field "Search Text" of group "Search" of tCard
   send "setSearch answer" to tCard
   tourWait 500
   set the dgHilitedLines of tGrid to 1
   put value("dataStoreGetDataOfItem(" & the dgHilitedIndexes of tGrid & ")", tCard) into tData
   if tData["Keyword"] is not "answer" then throw "the Dictionary's search for answer found" && tData["Keyword"]
   dispatch "dataGridSelectedChanged" to tCard with the dgHilitedIndexes of tGrid
   tourWait 800
   tourShot "revDictionary", "dictionary-entry"
   if tourDictionaryParts() is not tParts then throw "the Dictionary made its rows or its tree again for a search"
   -- the search taken away and the window opened again: it opens on what
   -- was searched for last, so on the whole list
   put empty into field "Search Text" of group "Search" of tCard
   send "setSearch" to tCard
   tourWait 500
   close stack "revDictionary"
   tourHelp "Dictionary"
   tourWait 1500
   tourDictionaryList
   if tourDictionaryParts() is not tParts then throw "the Dictionary made its rows or its tree again as it opened again"
   close stack "revDictionary"
end tour_dictionary

-- The ids of the controls of the list's first row and of the branches of
-- the tree. They stay the same while the Dictionary only shows something
-- else in them; all were deleted and made again for each search and each
-- opening, which took a Raspberry Pi seconds.
function tourDictionaryParts
   local tCard, tGrid, tTree, tParts, tId, i
   put the long id of card "Index" of stack "revDictionary" into tCard
   put the long id of group "Grid" of tCard into tGrid
   put the long id of group "Tree" of tCard into tTree
   get value("ColumnControlOfIndex(" & quote & "Keyword" & quote & ",1)", tGrid)
   put word 3 of it into tParts
   repeat with i = 1 to the number of groups of tTree
      put the id of group i of tTree into tId
      if the cBranch of group id tId of tTree is true then put comma & tId after tParts
   end repeat
   if the number of items of tParts < 2 then throw "the Dictionary shows no list or no tree"
   return tParts
end tourDictionaryParts

-- The list that the Dictionary opens with has each entry of its index, in
-- the order of their keywords; its first rows show them, and its columns
-- are beside each other, below their headers. (It is made once as the
-- Dictionary opens; it was made up to five times, and laid out for each
-- column.)
command tourDictionaryList
   local tCard, tGrid, tCount, tEntry, tWords, tSorted, tColumn, tLeft, tPlaces, i
   put the long id of card "Index" of stack "revDictionary" into tCard
   put the long id of group "Grid" of tCard into tGrid
   put the dgNumberOfRecords of tGrid into tCount
   if tCount is not the number of lines of the keys of revDocumentationDictionaryIndex() then throw "the Dictionary's list has" && tCount && "entries"
   repeat with i = 1 to tCount
      put value("dataStoreGetDataOfItem(" & i & ")", tCard) into tEntry
      put tEntry["Keyword"] & return after tWords
   end repeat
   put tWords into tSorted
   -- (each word as it is written small, on every platform: macOS's engine
   -- sorts a text that is Unicode by its capitals, which puts the entries
   -- [], \ and ^ after the letters. The list is sorted beforehand, in
   -- Documentation/dict.rows)
   set the caseSensitive to true
   sort lines of tSorted by toLower(each)
   set the caseSensitive to false
   if tWords is not tSorted then throw "the Dictionary's list is not in the order of its keywords:" && tourLineThatDiffers(tWords, tSorted)
   repeat with i = 1 to 5
      -- (the grid gives its cell as "control id <id> of me")
      get value("ColumnControlOfIndex(" & quote & "Keyword" & quote & "," & i & ")", tGrid)
      get the text of control id (word 3 of it) of tGrid
      if it is not line i of tWords then throw "the Dictionary's list shows" && it && "in row" && i & ", not" && line i of tWords
   end repeat
   put the left of group "dgHeader" of tGrid into tLeft
   repeat for each line tColumn in the dgProps["columns"] of tGrid
      if the dgColumnIsVisible[tColumn] of tGrid is not true then next repeat
      get value("ColumnControlOfIndex(" & quote & tColumn & quote & ",1)", tGrid)
      put the left of group tColumn of group "dgHeader" of tGrid & comma & the left of control id (word 3 of it) of tGrid into tPlaces
      if tPlaces is not tLeft & comma & tLeft then throw "the Dictionary's list has the column" && tColumn && "at" && tPlaces & ", not" && tLeft
      add the dgColumnWidth[tColumn] of tGrid to tLeft
   end repeat
end tourDictionaryList

-- The first line of pText that is not pRight's
function tourLineThatDiffers pText, pRight
   local i
   repeat with i = 1 to max(the number of lines of pText, the number of lines of pRight)
      if line i of pText is not line i of pRight then return "row" && i && "is" && quote & line i of pText & quote & ", not" && quote & line i of pRight & quote
   end repeat
   return "none differs"
end tourLineThatDiffers

-- its first card, and a card of each kind the tree on its left opens:
-- Getting Started, the User Guide, a sample script, a sample project
-- (its stack comes with OXTB7) and a tutorial (an article whose stack was
-- on RunRev's servers, which are gone)
on tour_resource_center
   local tCard
   tourHelp "Resource Center"
   tourWait 1000
   tourShot "revResourceCenter", "resource-center"
   repeat for each item tCard in "GettingStarted,UserGuide,Textmenu:populatingwithcontent,InternetChat,Hangman"
      if there is a card tCard of stack "revResourceCenter" then
         go card tCard of stack "revResourceCenter"
         tourWait 500
         tourShot "revResourceCenter", "resource-center-" & tourFileName(tCard)
      end if
   end repeat
   close stack "revResourceCenter"
end tour_resource_center

on tour_message_box
   local tGroup
   -- it works on the stack in front, as it does for a user
   tourSample
   go stack kSample
   -- Tools > Message Box closes a Message Box that is open and in front
   -- (revIDEShowMessageBox), as one a start left open is on Windows: the
   -- pick is of a box that is closed
   if the mode of stack "Message Box" is not 0 then
      close stack "Message Box"
      tourWait 200
   end if
   send "menuPick" && quote & "Message Box" & quote to button "Tools" of stack "revMenubar"
   tourWait 500
   -- with a line typed and its result, as a user sees them: an empty
   -- field shows nothing of the colour its words are drawn in
   tourMessageWords true
   tourShot "Message Box", "message-box"
   -- its other cards, as the buttons along its top show them (the ones
   -- that list the IDE's own globals and scripts have check boxes that
   -- name the IDE)
   put the long id of group "button tabs" of card 1 of stack "Message Box" into tGroup
   repeat for each item tCard in "Multiple Lines,Global Properties,Global Variables,pendingMessages,frontScripts,backScripts,stacksInUse"
      if there is not a button tCard of tGroup then
         tourRecord "INFO message box has no button" && tCard
         next repeat
      end if
      send "mouseUp" to button tCard of tGroup
      tourWait 400
      if tCard is "Multiple Lines" then tourMessageWords true
      tourShot "Message Box", "message-box-" & tourFileName(tCard)
   end repeat
   send "mouseUp" to button "Single Line" of tGroup
   tourMessageWords false
   close stack "Message Box"
end tour_message_box

-- A line in the Message Box's Single Line and Multiple Lines cards and its
-- result (pWords true), or none (false), as the box was
constant kTourMessage = "put 6 * 7"
command tourMessageWords pWords
   local tCard
   repeat for each item tCard in "Single Line,Multiple Lines"
      if there is not a card tCard of stack "Message Box" then next repeat
      if there is not a field "Message Field" of card tCard of stack "Message Box" then next repeat
      if there is not a field "Results" of card tCard of stack "Message Box" then next repeat
      lock messages
      if pWords then
         put kTourMessage into field "Message Field" of card tCard of stack "Message Box"
         put 6 * 7 into field "Results" of card tCard of stack "Message Box"
      else
         put empty into field "Message Field" of card tCard of stack "Message Box"
         put empty into field "Results" of card tCard of stack "Message Box"
      end if
      unlock messages
   end repeat
   -- (its words as they are drawn, not as a selection)
   select empty
end tourMessageWords

-- each section of the inspector for a button
on tour_inspector
   tourSample
   tourInspectorSections "button" && quote & "Hello" & quote, "Object Inspector", "inspector-"
end tour_inspector

-- and for a field, an image, the card and the stack, which have sections
-- of their own
on tour_field_inspector
   tourSample
   tourInspectorSections "field" && quote & "Words" & quote, "Object Inspector", "field-inspector-"
end tour_field_inspector

on tour_image_inspector
   local tDefault
   tourSample
   if there is not an image "Picture" of card 1 of stack kSample then
      put the defaultStack into tDefault
      set the defaultStack to kSample
      create image "Picture"
      set the rect of image "Picture" to 320,40,380,100
      set the defaultStack to tDefault
   end if
   tourInspectorSections "image" && quote & "Picture" & quote, "Object Inspector", "image-inspector-"
end tour_image_inspector

on tour_card_inspector
   tourSample
   tourInspectorSections empty, "Card Inspector", "card-inspector-"
end tour_card_inspector

on tour_stack_inspector
   tourSample
   tourInspectorSections empty, "Stack Inspector", "stack-inspector-"
end tour_stack_inspector

-- The inspector the Object menu's pItem opens (for pControl of the
-- sample's card, selected first), pictured in each section its Section
-- menu lists, as a click builds it
command tourInspectorSections pControl, pItem, pPrefix
   local tPalette, tSection, tSections, tFailed, tLine
   go stack kSample
   if pControl is empty then
      select empty
   else
      do "select" && pControl && "of card 1 of stack" && quote & kSample & quote
   end if
   send "menuPick" && quote & pItem & quote to button "Object" of stack "revMenubar"
   tourWait 800
   put tourInspector() into tPalette
   if tPalette is empty then throw "the inspector did not open"
   -- the menu as a click builds it for the object (the saved one is a
   -- stack's)
   try
      send "mouseDown 1" to button "Section" of this card of stack tPalette
   end try
   put the text of button "Section" of this card of stack tPalette into tSections
   tourRecord "INFO" && pPrefix & "sections" && tourJoin(tSections)
   put 0 into tLine
   repeat for each line tSection in tSections
      add 1 to tLine
      if tSection is empty or tSection is "-" or char 1 of tSection is "(" then next repeat
      try
         -- as a choice in the menu: its label is the section's, and
         -- menuPick is sent
         set the menuHistory of button "Section" of this card of stack tPalette to tLine
         tourWait 400
         tourShot tPalette, pPrefix & tourFileName(tSection)
      catch tError
         if tError is empty then put "(an error with no words)" into tError
         put tSection & ":" && tourJoin(line 1 to 4 of tError) & return after tFailed
      end try
   end repeat
   if tFailed is not empty then throw "sections that did not open:" && tourJoin(tFailed)
   close stack tPalette
   select empty
end tourInspectorSections

function tourInspector
   local tStack
   repeat for each line tStack in the openStacks
      if tStack begins with "revPropertyPalette" then return tStack
   end repeat
   return empty
end tourInspector

on tour_script_editor
   local tEditor
   tourSample
   edit the script of button "Hello" of card 1 of stack kSample
   tourWait 800
   put tourScriptEditor() into tEditor
   tourShot tEditor, "script-editor"
   close stack tEditor
end tour_script_editor

function tourScriptEditor
   local tStack
   repeat for each line tStack in the openStacks
      if tStack begins with "revNewScriptEditor" then return tStack
   end repeat
   throw "the Script Editor did not open"
end tourScriptEditor

-- The numbers beside a script's lines, at its top, its end and its middle.
-- On Linux they drifted away from the lines: beside line 10,500 it said
-- 9,844. No picture is taken: numbers a few lines off look right.
on tour_script_editor_lines
   local tEditor, tScript, tField, tNumbers, tProblems, tScroll, i
   tourSample
   repeat with i = 1 to 1200
      put "-- line" && i & return after tScript
   end repeat
   set the script of card 1 of stack kSample to tScript
   edit the script of card 1 of stack kSample
   tourWait 800
   put tourScriptEditor() into tEditor
   put the long id of field "Script" of group "Editor" of card "Main" of stack tEditor into tField
   put the long id of field "Numbers" of group "Gutter" of group "Editor" of card "Main" of stack tEditor into tNumbers
   repeat for each item tScroll in "0,100000,7000"
      set the vScroll of tField to tScroll
      tourWait 300
      put tourLineNumbers(tField, tNumbers) into tProblems
      if tProblems is not empty then exit repeat
   end repeat
   close stack tEditor
   set the script of card 1 of stack kSample to empty
   if tProblems is not empty then throw "the Script Editor's line numbers, scrolled to" && tScroll & ":" && tProblems
end tour_script_editor_lines

-- What is wrong with the numbers beside the lines that show
function tourLineNumbers pScript, pNumbers
   local tHeight, tFirst, tLast, tOff, tText, i
   put the effective textHeight of pScript into tHeight
   put the vScroll of pScript div tHeight + 2 into tFirst
   put the text of pScript into tText
   put min(tFirst + the height of pScript div tHeight - 3, the number of lines of tText) into tLast
   if tLast < tFirst + 5 then return "from" && tFirst && "to" && tLast & ": too few lines show"
   put the text of pNumbers into tText
   repeat with i = tFirst to tLast
      if line i of tText is not i then return "the number" && i && "is" && quote & line i of tText & quote
      put the formattedTop of line i of pNumbers - the formattedTop of line i of pScript into tOff
      if abs(tOff) > 3 then return i && "is" && tOff && "pixels from its line"
   end repeat
   if the formattedWidth of pNumbers > the width of pNumbers then
      return "they need" && the formattedWidth of pNumbers && "pixels and have" && the width of pNumbers
   end if
   return empty
end tourLineNumbers

on tour_application_browser
   tourSample
   send "menuPick" && quote & "Application Browser" & quote to button "Tools" of stack "revMenubar"
   tourWait 800
   tourShot "revApplicationOverview", "application-browser"
   close stack "revApplicationOverview"
end tour_application_browser

-- The Project Browser with no stack of the user's open, as a user who has
-- just started OXTB7 opens it (reported from an Intel Mac on 7.4.5: the
-- application stopped answering). The tour's own sample stack is closed
-- first; the steps after this one make it again.
on tour_project_browser_empty
   local tDefault, tHook, tLeft
   -- the stacks of the user's that earlier steps left in memory (the
   -- Start Center's samples, closed and kept) and the tour's own sample
   lock messages
   repeat for each line tStack in revFilterStacksList(the mainStacks)
      if tStack is "oxtbUiTour" then next repeat
      if the mode of stack tStack is not 0 then close stack tStack
      delete stack tStack
   end repeat
   unlock messages
   -- the tour is a stack too: the IDE asks revHookIsUserStack of each
   -- stack it would list, and a front script answers for this one
   put the defaultStack into tDefault
   set the defaultStack to "oxtbUiTour"
   if there is not a button "tourNotAUserStack" of card 1 of stack "oxtbUiTour" then
      create invisible button "tourNotAUserStack"
      set the script of button "tourNotAUserStack" to "function revHookIsUserStack pStack" & return \
            & "   if the short name of pStack is " & quote & "oxtbUiTour" & quote & " then return false" & return \
            & "   pass revHookIsUserStack" & return & "end revHookIsUserStack"
   end if
   put the long id of button "tourNotAUserStack" of card 1 of stack "oxtbUiTour" into tHook
   if there is a stack tDefault then set the defaultStack to tDefault
   insert the script of tHook into front
   put revFilterStacksList(the mainStacks) into tLeft
   if tLeft is empty then
      send "menuPick" && quote & "Project Browser" & quote to button "Tools" of stack "revMenubar"
      tourWait 1500
      if the mode of stack "revProjectBrowser" is not 0 then
         tourShot "revProjectBrowser", "project-browser-empty"
         close stack "revProjectBrowser"
         tourWait 300
      else
         put "the Project Browser did not open" into tLeft
      end if
   else
      put "a stack of the user's is open:" && line 1 of tLeft into tLeft
   end if
   remove the script of tHook from front
   if tLeft is not empty then throw tLeft
end tour_project_browser_empty

on tour_project_browser
   tourSample
   send "menuPick" && quote & "Project Browser" & quote to button "Tools" of stack "revMenubar"
   tourWait 800
   tourShot "revProjectBrowser", "project-browser"
end tour_project_browser

-- each pane, as its list on the left shows them
on tour_preferences
   local tPanes, tName
   send "menuPick" && quote & "Preferences" & quote to button "Edit" of stack "revMenubar"
   tourWait 800
   put the text of field "Menu" of card 1 of stack "revPreferencesGUI" into tPanes
   repeat with i = 1 to the number of lines of tPanes
      if line i of tPanes is empty then next repeat
      -- as a click does: the list's selectionChanged sends sectionChange,
      -- which goes to the pane's card
      set the hilitedLines of field "Menu" of this card of stack "revPreferencesGUI" to i
      send "sectionChange" to field "Menu" of this card of stack "revPreferencesGUI"
      tourWait 400
      put tourFileName(line i of tPanes) into tName
      tourShot "revPreferencesGUI", "preferences-" & tName
   end repeat
   close stack "revPreferencesGUI"
end tour_preferences

-- Preferences > Appearance > Interface size, on Linux (oxtbtoolbar): OXTB7
-- at 125%, as its menu sets it, then at 100% again. At 125% every window
-- is drawn a quarter again as large: the screen's rect is then in the
-- windows' units (engine/src/lnxdc.cpp), so it is the screen's pixels over
-- the pixelScale, OXTB7's windows are on it, the Tools palette laid out to
-- fit it, and each window on the screen is as large as its stack's rect
-- at that scale (lnxstack.cpp), the Tools palette's after it was laid out
-- again. Next to last, as the screen's rect stays in the windows'
-- units once a size has been chosen. A problem throws, so the step fails.
on tour_interface_size
   local tDevice, tBase, tMenu, tLine, tScreen, tProblems
   local tRect, tMinW, tMinH, tResizable, tMin
   if sSize is not empty then
      tourRecord "INFO interface size: the whole tour is at" && sSize & "%"
      exit tour_interface_size
   end if
   if not value("oxtbInterfaceSizable()", stack "oxtbToolbar") then
      tourRecord "INFO interface size: not on this platform"
      exit tour_interface_size
   end if
   put the screenRect into tDevice
   put value("oxtbInterfaceBaseScale()", stack "oxtbToolbar") into tBase
   send "menuPick" && quote & "Preferences" & quote to button "Edit" of stack "revMenubar"
   tourWait 800
   put lineOffset("Appearance", the text of field "Menu" of card 1 of stack "revPreferencesGUI") into tLine
   set the hilitedLines of field "Menu" of this card of stack "revPreferencesGUI" to tLine
   send "sectionChange" to field "Menu" of this card of stack "revPreferencesGUI"
   tourWait 400
   if there is not a button "oxtbInterfaceSize" of this card of stack "revPreferencesGUI" then
      throw "interface size: Preferences > Appearance has no Interface size menu"
   end if
   put the long id of button "oxtbInterfaceSize" of this card of stack "revPreferencesGUI" into tMenu
   if the label of tMenu is not "100%" then put "the menu says" && the label of tMenu && "before a size is chosen; " after tProblems
   send "menuPick" && quote & "125%" & quote to tMenu
   tourWait 2500
   if abs(the pixelScale - tBase * 1.25) > 0.001 then put "the pixelScale is" && the pixelScale && "at 125%, not" && tBase * 1.25 & "; " after tProblems
   if the label of tMenu is not "125%" then put "the menu says" && the label of tMenu && "at 125%; " after tProblems
   put the screenRect into tScreen
   if abs(item 3 of tScreen * the pixelScale - item 3 of tDevice) > 2 or abs(item 4 of tScreen * the pixelScale - item 4 of tDevice) > 2 then
      put "the screenRect is" && tScreen && "at 125% of a" && item 3 of tDevice & "x" & item 4 of tDevice && "screen; " after tProblems
   end if
   tourRecord "INFO interface size 125%: pixelScale" && the pixelScale & ", screenRect" && tScreen
   put the working screenRect into tScreen
   repeat for each item tStack in "revMenubar,revTools,revPreferencesGUI"
      if tStack is not among the lines of the openStacks then next repeat
      if the right of stack tStack > item 3 of tScreen or the bottom of stack tStack > item 4 of tScreen then
         put tStack && "runs off the screen at 125% (" & the rect of stack tStack & " on" && tScreen & "); " after tProblems
      end if
      tourRecord "INFO interface size 125%:" && tStack && the rect of stack tStack
   end repeat
   -- the windows' own sizes, as the window system has them
   put tourWindowSizes() after tProblems
   -- the user's stack at its own size: its window is its stack's rect at
   -- the screen's own pixelScale, not the Interface size's, its
   -- scaleFactor its own (oxtbInterfaceStackScale)
   tourSample
   go stack kSample
   tourWait 800
   if value("oxtbInterfaceKeepsStacks()", stack "oxtbToolbar") then
      if the scaleFactor of stack kSample is not 1 then put "the user's stack's scaleFactor is" && the scaleFactor of stack kSample && "at 125%; " after tProblems
      -- to the pixel, at a width 125% does not divide (401 was 320.8
      -- pixels drawn, then a 400-pixel window), and as small as its own
      -- minWidth and minHeight can be (they were the Interface size's)
      put the rect of stack kSample into tRect
      put the minWidth of stack kSample into tMinW
      put the minHeight of stack kSample into tMinH
      put the resizable of stack kSample into tResizable
      set the resizable of stack kSample to true
      set the minWidth of stack kSample to 401
      set the minHeight of stack kSample to the height of stack kSample
      set the width of stack kSample to 401
      tourWait 800
      put tourWindowSizes(kSample, tBase, 0) after tProblems
      put tourMinSize(kSample) into tMin
      if tMin is not empty and (item 1 of tMin is not round(401 * tBase) or item 2 of tMin is not round(the height of stack kSample * tBase)) then
         put "the user's stack's least size is" && tMin && "for a minWidth and minHeight of 401," & the height of stack kSample && "at" && tBase & "; " after tProblems
      end if
      tourRecord "INFO interface size 125%:" && kSample && "least size" && tMin
      -- 404 and 405 wide are both 324 view pixels at 0.8: the window
      -- changes with the stack all the same
      set the width of stack kSample to 404
      tourWait 400
      set the width of stack kSample to 405
      tourWait 800
      put tourWindowSizes(kSample, tBase, 0) after tProblems
      set the minWidth of stack kSample to tMinW
      set the minHeight of stack kSample to tMinH
      set the rect of stack kSample to tRect
      set the resizable of stack kSample to tResizable
   end if
   send "menuPick" && quote & "100%" & quote to tMenu
   tourWait 2500
   if abs(the pixelScale - tBase) > 0.001 then put "the pixelScale is" && the pixelScale && "at 100% again, not" && tBase & "; " after tProblems
   close stack "revPreferencesGUI"
   if tProblems is not empty then throw "interface size:" && tProblems
end tour_interface_size

-- Each of OXTB7's windows whose size on the screen is not its stack's at
-- the pixelScale, by more than a pixel or two: xdotool asks the window
-- system, so where there is none (a CI runner without it) nothing is said.
-- With pStacks and pScale, those stacks' windows at that scale instead
-- (a stack of the user's, at the screen's own), and with pTolerance, by
-- no more than that many pixels (0: its size at the scale, rounded).
function tourWindowSizes pStacks, pScale, pTolerance
   local tOut, tLines, tName, tW, tH, tProblems
   if pStacks is empty then put "revMenubar,revTools,revPreferencesGUI" into pStacks
   if pScale is empty then put the pixelScale into pScale
   if pTolerance is empty then put 2 into pTolerance
   put shell("for w in $(xdotool search --onlyvisible --name . 2>/dev/null); do echo " & quote & "$(xdotool getwindowname $w)" & tab & "$(xdotool getwindowgeometry $w | tail -1)" & quote & "; done") into tLines
   repeat for each line tLine in tLines
      set the itemDelimiter to tab
      put item 1 of tLine into tName
      put word 2 of item 2 of tLine into tW
      set the itemDelimiter to "x"
      put item 2 of tW into tH
      put item 1 of tW into tW
      set the itemDelimiter to comma
      if tW is not an integer or tH is not an integer then next repeat
      repeat for each item tStack in pStacks
         if tStack is not among the lines of the openStacks then next repeat
         if the title of stack tStack is not tName and not (the title of stack tStack is empty and the short name of stack tStack is tName) and not (the short name of stack tStack & " *" is tName) then next repeat
         tourRecord "INFO interface size:" && tStack && "window" && tW & "x" & tH && "for" && the width of stack tStack & "x" & the height of stack tStack
         if pTolerance is 0 then
            if tW is not round(the width of stack tStack * pScale) or tH is not round(the height of stack tStack * pScale) then
               put tStack & "'s window is" && tW & "x" & tH && "for a" && the width of stack tStack & "x" & the height of stack tStack && "stack at" && pScale & "; " after tProblems
            end if
         else if abs(tW - the width of stack tStack * pScale) > pTolerance or abs(tH - the height of stack tStack * pScale) > pTolerance then
            put tStack & "'s window is" && tW & "x" & tH && "for a" && the width of stack tStack & "x" & the height of stack tStack && "stack at" && pScale & "; " after tProblems
         end if
      end repeat
   end repeat
   return tProblems
end tourWindowSizes

-- the least size the window manager is given for pStack's window
-- ("width,height", from xprop's WM_NORMAL_HINTS, whose lines begin with
-- tabs), or empty where there is
-- no xdotool or xprop to ask
function tourMinSize pStack
   local tLines, tTitle
   put the title of stack pStack into tTitle
   if tTitle is empty then put the short name of stack pStack into tTitle
   put shell("for w in $(xdotool search --onlyvisible --name . 2>/dev/null); do echo " & quote & "$(xdotool getwindowname $w)" & tab & "$(xprop -id $w WM_NORMAL_HINTS 2>/dev/null | grep 'minimum size')" & quote & "; done") into tLines
   repeat for each line tLine in tLines
      set the itemDelimiter to tab
      if item 1 of tLine is not tTitle and item 1 of tLine is not tTitle & " *" then next repeat
      put item 2 to -1 of tLine into tLine
      set the itemDelimiter to comma
      if word -3 of tLine is an integer and word -1 of tLine is an integer then return word -3 of tLine & comma & word -1 of tLine
   end repeat
   return empty
end tourMinSize

-- Reset All Preferences to Defaults, as a click does. Last, as it resets
-- what the steps before set (the tour's preferences are thrown away)
on tour_preferences_reset
   send "menuPick" && quote & "Preferences" & quote to button "Edit" of stack "revMenubar"
   tourWait 800
   send "mouseUp" to button "Reset Preferences to Defaults" of this card of stack "revPreferencesGUI"
   tourWait 800
   tourShot "revPreferencesGUI", "preferences-after-reset"
   close stack "revPreferencesGUI"
end tour_preferences_reset

-- each card, by the buttons along its top
on tour_standalone_settings
   local tTabs, tTab
   tourSample
   send "menuPick" && quote & "Standalone Application Settings..." & quote to button "File" of stack "revMenubar"
   tourWait 800
   put "General,Stacks,Copy Files,Unix,Windows,OS X,BSD,SteamOS,Haiku,Android" into tTabs
   repeat for each item tTab in tTabs
      if there is not a button tTab of card 1 of stack "revStandaloneSettings" then next repeat
      send "mouseUp" to button tTab of card 1 of stack "revStandaloneSettings"
      tourWait 400
      tourShot "revStandaloneSettings", "standalone-settings-" & tourFileName(tTab)
   end repeat
   close stack "revStandaloneSettings"
end tour_standalone_settings

on tour_menu_builder
   tourSample
   go stack kSample
   send "menuPick" && quote & "Menu Builder" & quote to button "Tools" of stack "revMenubar"
   tourWait 800
   tourShot "revMenuManager", "menu-builder"
   close stack "revMenuManager"
end tour_menu_builder

-- Edit > Replicate..., for the sample's button: a modal dialog, pictured
-- while it waits
on tour_replicate
   tourSample
   go stack kSample
   select button "Hello" of card 1 of stack kSample
   tourMenuWindow "Edit", "Replicate...", "revReplicate", "replicate"
   select empty
end tour_replicate

-- the window a script error opens while Script Debug Mode is off, as the
-- IDE's errorDialog opens it (the tour's own catches errors first), for
-- an error in the sample's button
on tour_error_display
   local tError, tButton
   tourSample
   put the long id of button "Hello" of card 1 of stack kSample into tButton
   -- the lines the engine gives for a call of a function no script has
   -- (as for "put tourNoSuchHandler(1) into x" in the button's script;
   -- a real one, made with do, is the debugger's while Script Debug
   -- Mode is on): its kind and where it is, then the object
   put "219,1,7,tourNoSuchHandler" & return & "353,0,0," & tButton into tError
   set the executionError of stack "revErrorDisplay" to tError
   set the scriptError of stack "revErrorDisplay" to empty
   set the errorObject of stack "revErrorDisplay" to tButton
   modeless "revErrorDisplay"
   tourWait 600
   tourShot "revErrorDisplay", "error-display"
   -- the same error 20 seconds on, when the window greys it as older
   -- (revLineColors, which it sends itself then, here at once, with none
   -- pending, so it greys the newest), and with nothing selected: the
   -- words as they are drawn, not as a selection
   tourCancelPending "revLineColors"
   send "revLineColors" to this card of stack "revErrorDisplay"
   select empty
   tourWait 200
   tourShot "revErrorDisplay", "error-display-older"
   close stack "revErrorDisplay"
end tour_error_display

-- Cancel the messages pMessage pending
command tourCancelPending pMessage
   local tLine
   repeat for each line tLine in the pendingMessages
      if item 3 of tLine is pMessage then cancel item 1 of tLine
   end repeat
end tourCancelPending

-- Development > Plugins > Plugin Settings
on tour_plugin_settings
   tourSample
   go stack kSample
   tourMenuWindow "Development", "Plugins|Plugin Settings", "revPlugInEditor", "plugin-settings"
end tour_plugin_settings

-- Development > Plugins: each plugin OXTB7 ships, as its item opens it
on tour_plugins
   local tName
   tourSample
   go stack kSample
   -- (the menu's items are found in its text, built as a click builds it)
   send "mouseDown 1" to button "Development" of stack "revMenubar"
   repeat for each item tName in kPlugins
      -- (each a line in the log: a run that stops here says at which)
      tourRecord "INFO plugins: opening" && tName
      send "menuPick" && quote & "Plugins|" & tName & quote to button "Development" of stack "revMenubar"
      tourRecord "INFO plugins: opened" && tName & ", mode" && the mode of stack tName
      tourWait 800
      tourShot tName, "plugins-" & toLower(tName)
      -- (the sample plugin's Help tab is its second card)
      if tName is "revExample" then
         go card "Help" of stack tName
         tourShot tName, "plugins-revexample-help"
      end if
      tourRecord "INFO plugins: closing" && tName
      close stack tName
      tourRecord "INFO plugins: closed" && tName
   end repeat
end tour_plugins

-- the Icon chooser, as the Inspector's Icons & Border pane opens it for
-- the button's icon: its button beside the Icon field. It is modal: the
-- message that pictures and closes it is sent before it opens
on tour_icon_chooser
   local tPalette, tButton
   tourSample
   go stack kSample
   select button "Hello" of card 1 of stack kSample
   send "menuPick" && quote & "Object Inspector" & quote to button "Object" of stack "revMenubar"
   tourWait 800
   put tourInspector() into tPalette
   if tPalette is empty then throw "the inspector did not open"
   send "mouseDown 1" to button "Section" of this card of stack tPalette
   set the menuHistory of button "Section" of this card of stack tPalette to \
         lineOffset("Icons & Border", the text of button "Section" of this card of stack tPalette)
   tourWait 400
   repeat with i = 1 to the number of buttons of this card of stack tPalette
      if the script of button i of this card of stack tPalette contains \
            "put the cReturnValue of stack" && quote & "revIconChooser" & quote && "into fld" && quote & "icon" & quote then
         put the long id of button i of this card of stack tPalette into tButton
         exit repeat
      end if
   end repeat
   if tButton is empty then throw "no button opens the Icon chooser for the icon"
   send "tourShotWindow" && quote & "revIconChooser" & quote & comma & quote & "icon-chooser" & quote to me in 1200 milliseconds
   send "mouseUp 1" to tButton
   tourWait 300
   close stack tPalette
   select empty
end tour_icon_chooser

-- View > Rulers: the rulers above and beside the stack, then hidden again
on tour_rulers
   tourSample
   go stack kSample
   send "menuPick" && quote & "Rulers" & quote to button "View" of stack "revMenubar"
   tourWait 800
   tourShot "revRulersH", "rulers-horizontal"
   tourShot "revRulersV", "rulers-vertical"
   send "menuPick" && quote & "Rulers" & quote to button "View" of stack "revMenubar"
   tourWait 300
end tour_rulers

-- A picture of a part of the screen itself, taken with windows open. On
-- Windows 7.4.5 this stopped the engine once any stack's window had been
-- made (engine/src/w32dcs.cpp, WindowsLoadDwmApi); every other picture
-- of the tour is of a stack, which the engine draws itself. Where the
-- desktop lets an application read the screen, the picture is a PNG.
on tour_screen_snapshot
   local tData, tError
   tourSample
   go stack kSample
   tourWait 300
   try
      export snapshot from rect "40,40,140,100" to tData as PNG
   catch tError
   end try
   if byte 2 to 4 of tData is "PNG" then
      tourRecord "INFO a picture of the screen:" && the length of tData && "bytes"
   else if the platform is "Win32" or the platform is "Linux" then
      throw "no picture of a part of the screen:" && line 1 of tError
   else
      tourRecord "INFO no picture of the screen:" && line 1 of tError
   end if
end tour_screen_snapshot

-- pItem of the toolbar's menu pMenu, whose window pStack is pictured and
-- closed by a message sent before it opens: a modal one waits until then
command tourMenuWindow pMenu, pItem, pStack, pShot
   send "tourShotWindow" && quote & pStack & quote & comma & quote & pShot & quote to me in 1200 milliseconds
   send "menuPick" && quote & pItem & quote to button pMenu of stack "revMenubar"
   tourWait 1500
end tourMenuWindow

on tourShotWindow pStack, pShot
   if there is not a stack pStack or the mode of stack pStack is 0 then
      tourRecord "INFO no window" && pStack && "open for" && pShot
      exit tourShotWindow
   end if
   tourShot pStack, pShot
   close stack pStack
end tourShotWindow

on tour_find_and_replace
   send "menuPick" && quote & "Find and Replace..." & quote to button "Edit" of stack "revMenubar"
   tourWait 800
   tourShot "revSearch", "find-and-replace"
   close stack "revSearch"
end tour_find_and_replace

on tour_message_watcher
   tourDevelopment "Message Watcher", "revMessageWatcher", "message-watcher"
end tour_message_watcher

on tour_object_library
   -- (the first card of the Image Library's stack)
   tourDevelopment "Object Library", "revImageLibrary", "object-library"
end tour_object_library

on tour_image_library
   tourDevelopment "Image Library", "revImageLibrary", "image-library"
end tour_image_library

command tourDevelopment pItem, pStack, pShot
   send "menuPick" && quote & pItem & quote to button "Development" of stack "revMenubar"
   tourWait 800
   tourShot pStack, pShot
   close stack pStack
end tourDevelopment

-- the IDE's own answer and ask dialogs, pictured while they wait
on tour_answer
   send "tourShotDialog" && quote & "answer" & quote to me in 1 second
   answer "The quick brown fox jumps over the lazy dog." with "Cancel" or "OK"
end tour_answer

on tour_ask
   send "tourShotDialog" && quote & "ask" & quote to me in 1 second
   ask "What is your name?" with "Ada"
end tour_ask

on tourShotDialog pShot
   local tStack
   repeat for each line tStack in the openStacks
      if the mode of stack tStack >= 5 then
         tourShot tStack, pShot
         close stack tStack
         exit tourShotDialog
      end if
   end repeat
   tourRecord "INFO no dialog open for" && pShot
end tourShotDialog

----------------------------------------------------------------
-- Helpers

-- A choice from the Help menu, as the menu makes it
command tourHelp pWhich
   dispatch "oxtbHelpMenuPick" to stack "oxtbHelp" with pWhich
   tourWait 800
end tourHelp

-- A stack of the user's with a button and a field, saved, so that the
-- Standalone Settings open for it
command tourSample
   local tDefault
   if there is a stack kSample then exit tourSample
   put the defaultStack into tDefault
   create stack kSample
   set the defaultStack to kSample
   set the rect of stack kSample to 700,120,1100,420
   create button "Hello"
   set the rect of button "Hello" to 40,40,160,63
   create field "Words"
   set the rect of field "Words" to 40,80,300,180
   put "The quick brown fox jumps over the lazy dog." into field "Words"
   set the script of button "Hello" to "on mouseUp" & return & "   answer " & quote & "Hello" & quote & return & "end mouseUp"
   save stack kSample as (sWork & "/" & kSample & ".livecode")
   go stack kSample
   set the defaultStack to tDefault
end tourSample

-- A picture of pStack's card, then a look through it
command tourShot pStack, pName
   local tFile, tTitle
   if there is not a stack pStack then throw "no stack" && pStack
   if the mode of stack pStack is 0 then throw "the stack" && pStack && "is not open"
   add 1 to sCount
   put format("%02d", sCount) & "-" & pName & ".png" into tFile
   put the title of stack pStack into tTitle
   if tTitle is empty then put the short name of stack pStack into tTitle
   try
      export snapshot from this card of stack pStack to file (sOut & "/" & tFile) as PNG
   catch tError
      tourRecord "INFO no picture of" && pStack & ":" && tourJoin(line 1 of tError)
   end try
   tourRecord "SHOT" && tFile & tab & pStack & tab & tTitle
   if sSize is not empty then tourScreenShot pStack, tFile
   tourLook pStack, pName, tTitle
end tourShot

-- At an Interface size (tourInterfaceSize), the window too, as the screen
-- shows it ("<number>-<name>-screen.png"): the card's picture above is
-- drawn at the stack's own size, so it shows nothing of how the window is
-- drawn at the size
command tourScreenShot pStack, pFile
   local tDefault, tImage
   replace ".png" with "-screen.png" in pFile
   tourRecord "INFO window" && pStack && the rect of stack pStack && "on" && the working screenRect
   put the defaultStack into tDefault
   try
      set the defaultStack to "oxtbUiTour"
      import snapshot from window (the windowID of stack pStack)
      put the long id of last image of card 1 of stack "oxtbUiTour" into tImage
      export tImage to file (sOut & "/" & pFile) as PNG
      delete tImage
   catch tError
      tourRecord "INFO no screen picture of" && pStack & ":" && tourJoin(line 1 of tError)
   end try
   set the defaultStack to tDefault
end tourScreenShot

-- Looks through the controls a user sees on pStack's card
command tourLook pStack, pShot, pTitle
   local tCard, tControl, tWidth, tHeight
   put the long id of this card of stack pStack into tCard
   put the width of stack pStack into tWidth
   -- (with the part of the card a window with a menu bar is scrolled by:
   -- on MacOS the bar is in the system's, and the toolbar's buttons,
   -- under where it would be, are in the window all the same)
   put the height of stack pStack + the vScroll of stack pStack into tHeight
   tourBrandCheck pShot, "title", pTitle
   put empty into sWorded
   put empty into sIconShot
   repeat with i = 1 to the number of controls of tCard
      put the long id of control i of tCard into tControl
      try
         tourLookAt pShot, tControl, tWidth, tHeight
      catch tError
         if tError is empty then put "(an error with no words)" into tError
         tourRecord "INFO the look stopped at" && tControl & ":" && tourJoin(line 1 to 4 of tError)
      end try
   end repeat
   tourOverlaps pShot
   tourDescentDone
end tourLook

-- The stack tourLabelInk copies check boxes to goes when a window has been
-- looked through, so that no window the tour opens next lists it (the
-- Message Box named it as its stack, the Application Browser listed it)
command tourDescentDone
   if there is a stack kDescent then
      lock messages
      delete stack kDescent
      unlock messages
   end if
end tourDescentDone

command tourLookAt pShot, pControl, pWidth, pHeight
   local tName, tWords, tDrawn
   if not tourShown(pControl, pWidth, pHeight) then exit tourLookAt
   put tourControlName(pControl) into tName
   switch word 1 of pControl
      case "button"
         tourLookButton pShot, pControl, tName
         break
      case "field"
         tourLookField pShot, pControl, tName
         break
   end switch
   if the tooltip of pControl is not empty then
      tourBrandCheck pShot, tName && "tooltip", the tooltip of pControl
   end if
   -- words past the window's edge: what is drawn of it (a check box
   -- wider than its window, its words inside it, is not)
   if word 1 of pControl is among the items of "button,field" and tourHasWords(pControl) then
      tourInkCheck pShot, pControl, tName
      put tourWordsRect(pControl) into tWords
      put tourDrawnRect(pControl) into tDrawn
      put word 5 to -1 of pControl & tab & tWords & tab & tName & tab \
            & tDrawn & return after sWorded
      if tDrawn is not empty and (item 3 of tDrawn > pWidth + 2 or item 4 of tDrawn > pHeight + 2) \
            and not tourInScroller(pControl) then
         tourRecord "FIT" && pShot & tab & tName & tab & "past the window's edge (" & the rect of pControl & " in" && pWidth & "x" & pHeight & ")"
      end if
      -- or before its left edge, some of them cut by it: a right-aligned
      -- label's, in a field that starts past it ("Custom URL Scheme" on
      -- the Android pane)
      if tWords is not empty and item 1 of tWords < -1 and item 3 of tWords > 1 \
            and not tourInScroller(pControl) then
         tourRecord "FIT" && pShot & tab & tName & tab & "its words start past the window's left edge (at" && item 1 of tWords & ")"
      end if
   end if
end tourLookAt

-- whether pControl is in a group that scrolls it: that group shows the
-- part of it in the window, and a scroll bar for the rest
function tourInScroller pControl
   local tOwner
   put the long id of the owner of pControl into tOwner
   repeat while word 1 of tOwner is "group"
      if the vScrollbar of tOwner or the hScrollbar of tOwner then return true
      put the long id of the owner of tOwner into tOwner
   end repeat
   return false
end tourInScroller

-- the width of the part of pControl that the locked groups it is in
-- show: a locked group cuts off what is outside it (not a scrolling
-- one's, whose controls are meant to go past it)
function tourShownWidth pControl
   local tLeft, tRight, tOwner
   put item 1 of the rect of pControl into tLeft
   put item 3 of the rect of pControl into tRight
   put the long id of the owner of pControl into tOwner
   repeat while word 1 of tOwner is "group"
      if the lockLoc of tOwner and not (the vScrollbar of tOwner or the hScrollbar of tOwner) then
         put max(tLeft, item 1 of the rect of tOwner) into tLeft
         put min(tRight, item 3 of the rect of tOwner) into tRight
      end if
      put the long id of the owner of tOwner into tOwner
   end repeat
   return max(0, tRight - tLeft)
end tourShownWidth

command tourLookButton pShot, pButton, pName
   local tLabel, tNeeds, tHas
   put the label of pButton into tLabel
   if tLabel is empty then put the short name of pButton into tLabel
   if the style of pButton is "menu" then
      -- a menu bar's menu, as a click builds it
      if the menuMode of pButton is "pulldown" then
         try
            send "mouseDown 1" to pButton
         end try
      end if
      tourBrandCheck pShot, pName, tLabel & return & the text of pButton
      -- a menu bar's title: its words in its width
      if the menuMode of pButton is "pulldown" and the showName of pButton then
         put tourTextWidth(pButton, tLabel) into tNeeds
         if tNeeds > the width of pButton then
            tourRecord "FIT" && pShot & tab & pName & tab & "its title needs" && tNeeds && "pixels and has" && the width of pButton
         end if
      end if
      exit tourLookButton
   end if
   if not the showName of pButton then
      tourIconCheck pShot, pButton, pName
      exit tourLookButton
   end if
   tourBrandCheck pShot, pName, tLabel
   if the style of pButton is not among the items of kLabelStyles then exit tourLookButton
   if the icon of pButton is not 0 then exit tourLookButton
   -- (its formattedWidth counts the margin after the label too)
   put the formattedWidth of pButton - tourMargin(pButton, 3) into tNeeds
   put tourShownWidth(pButton) into tHas
   if tNeeds > tHas + 2 then
      tourRecord "FIT" && pShot & tab & pName & tab & "its label needs" && tNeeds && "pixels and has" && tHas
   end if
   if the style of pButton is among the items of "checkbox,radioButton" and the number of lines of tLabel is 1 then
      tourDescentCheck pShot, pButton, pName
   end if
end tourLookButton

-- A check box's or radio button's line of words, whose bottoms (the tails
-- of g, p and y) the button may cut: LiveCode 7.1.4 places the line for a
-- font that goes 2 pixels below its baseline, and Linux's go further, so
-- a check box no taller than its words lost them ("Live Resizin"). The
-- label is pictured in a copy of the button as tall as it, and in one 20
-- pixels taller, and the pixels of its words counted beside the box: fewer
-- in the first is a FIT.
command tourDescentCheck pShot, pButton, pName
   local tTight, tRoomy
   put tourLabelInk(pButton, 0) into tTight
   put tourLabelInk(pButton, 20) into tRoomy
   if tTight < tRoomy - 2 then
      tourRecord "FIT" && pShot & tab & pName & tab & "the bottoms of its words are cut:" && tTight && "of their" && tRoomy && "pixels show (" & the effective textFont of pButton && the effective textSize of pButton & ", in" && the height of pButton && "pixels)"
   end if
end tourDescentCheck

-- The pixels of pButton's words, in a copy of it pMore pixels taller in
-- kDescent, black on white: those darker than middle grey right of its box
function tourLabelInk pButton, pMore
   local tDefault, tCard, tCopy, tData, tWidth, tHeight, tLeft, tCount, i, x, y
   lock messages
   if there is not a stack kDescent then
      put the defaultStack into tDefault
      create invisible stack kDescent
      set the defaultStack to kDescent
      set the rect of stack kDescent to 0,0,1000,300
      set the backgroundColor of stack kDescent to "255,255,255"
      create image "Picture"
      hide image "Picture"
      set the defaultStack to tDefault
   end if
   put the long id of this card of stack kDescent into tCard
   copy pButton to tCard
   put the long id of last button of tCard into tCopy
   set the textFont of tCopy to the effective textFont of pButton
   set the textSize of tCopy to the effective textSize of pButton
   set the textStyle of tCopy to the effective textStyle of pButton
   set the foregroundColor of tCopy to "0,0,0"
   set the opaque of tCopy to false
   set the enabled of tCopy to true
   set the rect of tCopy to 0, 0, the width of pButton, the height of pButton + pMore
   export snapshot from rect (the rect of tCopy) of tCard to image "Picture" of tCard
   delete tCopy
   unlock messages
   put the imageData of image "Picture" of tCard into tData
   put the width of image "Picture" of tCard into tWidth
   put the height of image "Picture" of tCard into tHeight
   -- (the box: its left margin and CHECK_SIZE, 13, in engine/src/button.h)
   put tourMargin(pButton, 1) + 14 into tLeft
   put 0 into tCount
   repeat with y = 0 to tHeight - 1
      repeat with x = tLeft to tWidth - 1
         put (y * tWidth + x) * 4 into i
         if byteToNum(byte i + 2 of tData) + byteToNum(byte i + 3 of tData) + byteToNum(byte i + 4 of tData) < 384 then
            add 1 to tCount
         end if
      end repeat
   end repeat
   return tCount
end tourLabelInk

-- A field that shows words, not one to type in: its lines must fit, when
-- it has no scroll bar to show the rest (an input's words scroll as they
-- are typed)
command tourLookField pShot, pField, pName
   local tText, tNeeds, tHas
   put the text of pField into tText
   if tText is empty then exit tourLookField
   tourBrandCheck pShot, pName, tText
   tourReadCheck pShot, pField, pName
   if not the lockText of pField then exit tourLookField
   -- (a cell of a data grid's table is cut at its column's width, as a
   -- table's is: a user widens the column by dragging its header)
   if the long name of pField contains "group" && quote & "dgList" & quote then exit tourLookField
   if the dontWrap of pField and not the hScrollbar of pField and the width of pField > 4 then
      put the formattedWidth of pField - tourMargin(pField, 3) into tNeeds
      put tourShownWidth(pField) - the borderWidth of pField into tHas
      if tNeeds > tHas + 2 then
         tourRecord "FIT" && pShot & tab & pName & tab & "its words need" && tNeeds && "pixels and it has" && tHas
      end if
   end if
   -- (more than half a line hidden at the bottom: less is the descent of
   -- the last line's letters, which shows)
   if not the vScrollbar of pField and the height of pField > 4 then
      put the formattedHeight of pField - tourMargin(pField, 4) into tNeeds
      put the height of pField - the borderWidth of pField into tHas
      if tNeeds > tHas + the effective textHeight of pField / 2 then
         tourRecord "FIT" && pShot & tab & pName & tab & "its lines need" && tNeeds && "pixels and it has" && tHas
      end if
   end if
end tourLookField

-- A list's selected line: its words (not the line's picture before them)
-- in a picture of its window's card, as the engine draws it. The hilite is the
-- picture's commonest lightness; the words, the lightness farthest from it.
-- Less than kReadContrast (of 255) apart, they do not read: a READ.
constant kReadContrast = 90
command tourReadCheck pShot, pField, pName
   local tLine, tRect, tBox, tPicture, tData, tLuma, tCount, tHilite, tFar, tStack, tImage, tWidth, i
   if not the listBehavior of pField then exit tourReadCheck
   put item 1 of the hilitedLines of pField into tLine
   if tLine is not an integer then exit tourReadCheck
   if word 1 to -1 of line tLine of the text of pField is empty then exit tourReadCheck
   put the formattedRect of word 1 to -1 of line tLine of pField into tRect
   -- the part of it the field shows, inside its border and scroll bar
   put the rect of pField into tBox
   add the borderWidth of pField to item 1 of tBox
   add the borderWidth of pField to item 2 of tBox
   subtract the borderWidth of pField from item 3 of tBox
   subtract the borderWidth of pField from item 4 of tBox
   if the vScrollbar of pField then subtract the scrollbarWidth of pField from item 3 of tBox
   put max(item 1 of tRect, item 1 of tBox) into item 1 of tRect
   put max(item 2 of tRect, item 2 of tBox) into item 2 of tRect
   put min(item 3 of tRect, item 3 of tBox) into item 3 of tRect
   put min(item 4 of tRect, item 4 of tBox) into item 4 of tRect
   if item 3 of tRect - item 1 of tRect < 4 or item 4 of tRect - item 2 of tRect < 4 then exit tourReadCheck
   -- the field's stack: what follows the first "of" before "stack" in its
   -- long id
   put the long id of pField into tStack
   delete char 1 to offset(" of stack ", tStack) + 3 of tStack
   -- (a picture of the card, as tourShot takes one, read in tRect)
   export snapshot from this card of stack (the short name of tStack) to tPicture as PNG
   put the long id of image "oxtbUiTourPicture" of card 1 of stack "oxtbUiTour" into tImage
   set the text of tImage to tPicture
   put the imageData of tImage into tData
   put the width of tImage into tWidth
   repeat with y = item 2 of tRect to item 4 of tRect - 1
      repeat with x = item 1 of tRect to item 3 of tRect - 1
         put (y * tWidth + x) * 4 into i
         put round((299 * byteToNum(byte i + 2 of tData) + 587 * byteToNum(byte i + 3 of tData) \
               + 114 * byteToNum(byte i + 4 of tData)) / 1000) into tLuma
         add 1 to tCount[tLuma]
      end repeat
   end repeat
   put empty into tHilite
   repeat for each key k in tCount
      if tHilite is empty or tCount[k] > tCount[tHilite] then put k into tHilite
   end repeat
   put 0 into tFar
   repeat for each key k in tCount
      put max(tFar, abs(k - tHilite)) into tFar
   end repeat
   if tFar < kReadContrast then
      tourRecord "READ" && pShot & tab & pName & tab & "its selected line's words are" && tFar && "from its hilite in lightness (" & kReadContrast && "needed)"
   end if
end tourReadCheck

-- A button that is a picture alone (its icon, with no words): the picture
-- must show on its window. In a picture of the card, where the engine
-- draws the icon (centred in the button) and 2 pixels round it, the
-- commonest lightness is what the icon is drawn on; the lightness farthest
-- from it, the icon's. Less than kIconContrast (of 255) apart, a user
-- cannot see it: an ICON (black arrows on a dark grey window). Left out:
-- a button that is disabled, in itself or in a group (drawn faint on
-- purpose); one wider or taller than kIconMost, which is not an icon but a
-- bar or a picture (the Message Box's drag bar, the Image Library's
-- pictures); and one whose picture is one lightness all through (0 apart),
-- which draws nothing there on purpose (the Message Box's "wraptext", the
-- Inspector's empty pattern wells).
constant kIconContrast = 45
constant kIconMost = 64
command tourIconCheck pShot, pButton, pName
   local tFar
   put tourIconFar(pShot, pButton) into tFar
   if tFar is an integer and tFar > 0 and tFar < kIconContrast then
      tourRecord "ICON" && pShot & tab & pName & tab & "its picture (icon" && the icon of pButton & ", at" && the rect of pButton & ") is" && tFar && "from what it is drawn on in lightness (" & kIconContrast && "needed)"
   end if
end tourIconCheck

-- How far, of 255, pButton's icon is in lightness from what it is drawn on
-- in a picture of its card (tourIconCheck), or empty for a button that is
-- left out. The picture is taken once for each pShot.
function tourIconFar pShot, pButton
   local tObject, tRect, tBox, tSize, tInset
   if the icon of pButton is 0 then return empty
   if the width of pButton > kIconMost or the height of pButton > kIconMost then return empty
   put pButton into tObject
   repeat while word 1 of tObject is among the items of "button,group"
      if not the enabled of tObject then return empty
      put word 5 to -1 of tObject into tObject
   end repeat
   -- inside its border, if it draws one
   put the rect of pButton into tBox
   put 1 into tInset
   if the showBorder of pButton then add the borderWidth of pButton to tInset
   add tInset to item 1 of tBox
   add tInset to item 2 of tBox
   subtract tInset from item 3 of tBox
   subtract tInset from item 4 of tBox
   -- where its icon is drawn, if the engine finds it as tourIconSize does
   put tBox into tRect
   put tourIconSize(pButton) into tSize
   if tSize is not empty then
      put item 1 of the loc of pButton - item 1 of tSize div 2 - 2 into item 1 of tRect
      put item 2 of the loc of pButton - item 2 of tSize div 2 - 2 into item 2 of tRect
      put item 1 of tRect + item 1 of tSize + 4 into item 3 of tRect
      put item 2 of tRect + item 2 of tSize + 4 into item 4 of tRect
      put max(item 1 of tRect, item 1 of tBox) into item 1 of tRect
      put max(item 2 of tRect, item 2 of tBox) into item 2 of tRect
      put min(item 3 of tRect, item 3 of tBox) into item 3 of tRect
      put min(item 4 of tRect, item 4 of tBox) into item 4 of tRect
   end if
   if item 3 of tRect - item 1 of tRect < 3 or item 4 of tRect - item 2 of tRect < 3 then return empty
   tourCardPicture pShot, pButton
   return tourFarIn(tRect)
end tourIconFar

-- A picture of pControl's card, in sIconData, taken once for each pShot
command tourCardPicture pShot, pControl
   local tStack, tPicture, tImage
   if sIconShot is pShot then exit tourCardPicture
   -- the control's stack: what follows the first "of stack" in its long id
   put the long id of pControl into tStack
   delete char 1 to offset(" of stack ", tStack) + 3 of tStack
   export snapshot from this card of stack (the short name of tStack) to tPicture as PNG
   put the long id of image "oxtbUiTourPicture" of card 1 of stack "oxtbUiTour" into tImage
   set the text of tImage to tPicture
   put the imageData of tImage into sIconData
   put the width of tImage into sIconWidth
   put pShot into sIconShot
end tourCardPicture

-- In pRect of the picture of the card (tourCardPicture), how far, of 255,
-- the lightness farthest from the commonest one is from it: the
-- commonest is what is drawn on, the farthest what is drawn. Empty for
-- less than 3 pixels each way in the picture.
function tourFarIn pRect
   local tLuma, tCount, tFace, tFar, i
   -- (only what is in the picture: the card's width, and its rows)
   put max(0, item 1 of pRect) into item 1 of pRect
   put max(0, item 2 of pRect) into item 2 of pRect
   put min(sIconWidth, item 3 of pRect) into item 3 of pRect
   put min(item 4 of pRect, the number of bytes of sIconData div (4 * sIconWidth)) into item 4 of pRect
   if item 3 of pRect - item 1 of pRect < 3 or item 4 of pRect - item 2 of pRect < 3 then return empty
   repeat with y = item 2 of pRect to item 4 of pRect - 1
      repeat with x = item 1 of pRect to item 3 of pRect - 1
         put (y * sIconWidth + x) * 4 into i
         put round((299 * byteToNum(byte i + 2 of sIconData) + 587 * byteToNum(byte i + 3 of sIconData) \
               + 114 * byteToNum(byte i + 4 of sIconData)) / 1000) into tLuma
         add 1 to tCount[tLuma]
      end repeat
   end repeat
   put empty into tFace
   repeat for each key k in tCount
      if tFace is empty or tCount[k] > tCount[tFace] then put k into tFace
   end repeat
   put 0 into tFar
   repeat for each key k in tCount
      put max(tFar, abs(k - tFace)) into tFar
   end repeat
   return tFar
end tourFarIn

-- A control's words: they must stand out from what they are drawn on. In
-- the picture of the card, where its words are (tourWordsRect), the
-- commonest lightness is what they are drawn on and the farthest from it
-- the words'. Less than kInkContrast (of 255) apart, a user cannot read
-- them: an INK (white words on a white card, black ones on a dark grey
-- window). Left out: a control that is disabled, in itself or in a group
-- (drawn faint on purpose), a button with a picture, and a menu, whose
-- words are its choice (none, in an empty combo box), not its name.
constant kInkContrast = 90
command tourInkCheck pShot, pControl, pName
   local tObject, tRect, tFar
   put pControl into tObject
   repeat while word 1 of tObject is among the items of "button,field,group"
      if not the enabled of tObject then exit tourInkCheck
      put word 5 to -1 of tObject into tObject
   end repeat
   if word 1 of pControl is "button" and (the icon of pControl is not 0 or the style of pControl is "menu") then exit tourInkCheck
   put tourWordsRect(pControl) into tRect
   if the number of items of tRect is not 4 then exit tourInkCheck
   if tourDrawnOver(pControl, tRect) then exit tourInkCheck
   tourCardPicture pShot, pControl
   put tourFarIn(tRect) into tFar
   if tFar is an integer and tFar < kInkContrast then
      tourRecord "INK" && pShot & tab & pName & tab & "its words are" && tFar && "from what they are drawn on in lightness (" & kInkContrast && "needed)"
   end if
end tourInkCheck

-- Is a shape or a picture of pControl's card drawn over pRect of it, by
-- more than 2 pixels each way? (A sample that throws balls about its
-- card throws them over its buttons: what is measured there is a ball,
-- not the button's words.) Only a visible graphic or image in front of
-- pControl counts; a button or field over another is tourOverlapsIn's.
function tourDrawnOver pControl, pRect
   local tCard, tOver
   put the long id of pControl into tCard
   delete char 1 to offset(" of card ", tCard) + 3 of tCard
   repeat with i = the layer of pControl + 1 to the number of controls of tCard
      if word 1 of the name of control i of tCard is not among the items of "graphic,image" then next repeat
      if not the visible of control i of tCard then next repeat
      put the rect of control i of tCard into tOver
      if min(item 3 of tOver, item 3 of pRect) - max(item 1 of tOver, item 1 of pRect) > 2 \
            and min(item 4 of tOver, item 4 of pRect) - max(item 2 of tOver, item 2 of pRect) > 2 then return true
   end repeat
   return false
end tourDrawnOver

-- The width and height of pButton's icon, found where the engine looks
-- (engine/src/object.cpp, MCObject::resolveimage): its stack, that stack's
-- main stack and substacks, then each main stack in memory and its
-- substacks. Empty if none has it.
function tourIconSize pButton
   local tId, tStack, tMain, tStacks, tImage
   put the icon of pButton into tId
   put the long id of pButton into tStack
   delete char 1 to offset(" of stack ", tStack) + 3 of tStack
   put the short name of tStack into tStack
   put the mainStack of stack tStack into tMain
   put tStack & return & tMain & return & the substacks of stack tMain into tStacks
   repeat for each line tMain in the mainStacks
      put return & tMain & return & the substacks of stack tMain after tStacks
   end repeat
   repeat for each line tStack in tStacks
      if tStack is empty then next repeat
      if there is an image id tId of stack tStack then
         put the long id of image id tId of stack tStack into tImage
         return the width of tImage & comma & the height of tImage
      end if
   end repeat
   return empty
end tourIconSize

-- A control's words under another control drawn in front of them, in
-- the same group or card ("Debug" under "Handler" in the Script Editor's
-- menu bar, the Android pane's In App Purchasing under its check box)
command tourOverlaps pShot
   local tLine
   repeat for each line tLine in tourOverlapsIn(sWorded)
      tourRecord "FIT" && pShot & tab & tLine
   end repeat
end tourOverlaps

-- pWorded: a line for each control with words, in the card's order (the
-- last is in front), tab-separated: its owner, the rect of its words
-- (tourWordsRect), its name and the rect of what is drawn of it
-- (tourDrawnRect). Returns "<name> <tab> under <name>" for each control
-- whose words a control in front of it covers by more than 2 pixels each
-- way. (The rects of two neighbours' controls often overlap, a label's
-- field taller than its words; their words do not.)
function tourOverlapsIn pWorded
   local tA, tB, tCount, tFound
   set the itemDelimiter to tab
   put the number of lines of pWorded into tCount
   repeat with i = 1 to tCount
      put line i of pWorded into tA
      if item 2 of tA is empty then next repeat
      repeat with j = i + 1 to tCount
         put line j of pWorded into tB
         if item 1 of tA is not item 1 of tB or item 4 of tB is empty then next repeat
         if tourOverlapBy(item 2 of tA, item 4 of tB) > 2 then
            put item 3 of tA & tab & "under" && item 3 of tB & return after tFound
         end if
      end repeat
   end repeat
   delete the last char of tFound
   return tFound
end tourOverlapsIn

-- Where a control's words are drawn, as a rect inside it (empty: none).
-- A field's: its lines' words, as the engine lays them out. A button's:
-- its label, placed by its textAlign and margins, as high as its font
-- (a check box's or radio button's box is part of it); all of it, when
-- it has an icon
function tourWordsRect pControl
   local tRect, tWords, tLine, tWidth, tMiddle, tHalf
   put the rect of pControl into tRect
   if word 1 of pControl is "field" then
      repeat with i = 1 to min(the number of lines of the text of pControl, 50)
         if word 1 to -1 of line i of the text of pControl is empty then next repeat
         put the formattedRect of word 1 to -1 of line i of pControl into tLine
         if tWords is empty then
            put tLine into tWords
         else
            put min(item 1 of tWords, item 1 of tLine) into item 1 of tWords
            put min(item 2 of tWords, item 2 of tLine) into item 2 of tWords
            put max(item 3 of tWords, item 3 of tLine) into item 3 of tWords
            put max(item 4 of tWords, item 4 of tLine) into item 4 of tWords
         end if
      end repeat
      return tourClip(tWords, tRect)
   end if
   if word 1 of pControl is not "button" then return tRect
   if the icon of pControl is not 0 then return tRect
   put the formattedWidth of pControl - tourMargin(pControl, 1) - tourMargin(pControl, 3) into tWidth
   put round((item 2 of tRect + item 4 of tRect) / 2) into tMiddle
   put round(the effective textSize of pControl * 0.6) into tHalf
   switch the textAlign of pControl
      case "left"
         put item 1 of tRect + tourMargin(pControl, 1) into tLine
         break
      case "right"
         put item 3 of tRect - tourMargin(pControl, 3) - tWidth into tLine
         break
      default
         put round((item 1 of tRect + item 3 of tRect - tWidth) / 2) into tLine
   end switch
   return tourClip(tLine & comma & tMiddle - tHalf & comma & tLine + tWidth & comma & tMiddle + tHalf, tRect)
end tourWordsRect

-- What a user sees drawn of a control: all of its rect, but for a field
-- with no fill, border or scroll bar and a button that draws only its
-- label (a check box and a radio button, with their box; a transparent
-- one with no border or icon; a menu bar's menu), whose words are all
function tourDrawnRect pControl
   if word 1 of pControl is "field" then
      if the opaque of pControl or the showBorder of pControl \
            or the vScrollbar of pControl or the hScrollbar of pControl then return the rect of pControl
      return tourWordsRect(pControl)
   end if
   if word 1 of pControl is not "button" then return the rect of pControl
   switch the style of pControl
      case "checkbox"
      case "radioButton"
         return tourWordsRect(pControl)
      case "transparent"
         if the showBorder of pControl or the icon of pControl is not 0 then return the rect of pControl
         return tourWordsRect(pControl)
      case "menu"
         if the menuMode of pControl is "pulldown" then return tourWordsRect(pControl)
         return the rect of pControl
      default
         return the rect of pControl
   end switch
end tourDrawnRect

-- The part of pRect inside pBox (empty: none)
function tourClip pRect, pBox
   if pRect is empty then return empty
   put max(item 1 of pRect, item 1 of pBox) into item 1 of pRect
   put max(item 2 of pRect, item 2 of pBox) into item 2 of pRect
   put min(item 3 of pRect, item 3 of pBox) into item 3 of pRect
   put min(item 4 of pRect, item 4 of pBox) into item 4 of pRect
   if item 3 of pRect <= item 1 of pRect or item 4 of pRect <= item 2 of pRect then return empty
   return pRect
end tourClip

-- By how many pixels two rects overlap, the less of the two ways
function tourOverlapBy pA, pB
   set the itemDelimiter to comma
   return min(min(item 3 of pA, item 3 of pB) - max(item 1 of pA, item 1 of pB), \
         min(item 4 of pA, item 4 of pB) - max(item 2 of pA, item 2 of pB))
end tourOverlapBy

function tourHasWords pControl
   if word 1 of pControl is "field" then return the text of pControl is not empty
   return the showName of pControl and (the label of pControl is not empty or the short name of pControl is not empty)
end tourHasWords

-- How wide pText is in pObject's font, size and style: drawn in a field
-- of the tour's own, with no margins
function tourTextWidth pObject, pText
   local tField
   put the long id of field "oxtbUiTourMeasure" of card 1 of stack "oxtbUiTour" into tField
   set the dontWrap of tField to true
   set the margins of tField to 0
   set the textFont of tField to the effective textFont of pObject
   set the textSize of tField to the effective textSize of pObject
   set the textStyle of tField to the effective textStyle of pObject
   -- (a menu's "&" marks its key: "&&" is one "&")
   replace "&&" with numToChar(1) in pText
   replace "&" with empty in pText
   replace numToChar(1) with "&" in pText
   set the text of tField to pText
   return the formattedWidth of tField
end tourTextWidth

-- One BRAND line for each of LiveCode's or OXT Lite's names in pText
command tourBrandCheck pShot, pWhere, pText
   local tWord, tLine
   repeat for each item tWord in kBrandWords
      put tourLineWith(tWord, pText) into tLine
      if tLine is not empty then
         tourRecord "BRAND" && pShot & tab & pWhere & tab & tWord & tab & tLine
      end if
   end repeat
end tourBrandCheck

-- The first line of pText with pWord as a word of its own, in its letters,
-- at most 100 characters of it: not after a letter, and not followed by a
-- lower case one ("Rev" and "RevOnline", not "Review" or "revIDE")
function tourLineWith pWord, pText
   local tLine, tAt, tNext, tBefore, tAfter, tLower, tLetters
   put "abcdefghijklmnopqrstuvwxyz" into tLower
   put tLower & toUpper(tLower) into tLetters
   set the caseSensitive to true
   repeat for each line tLine in pText
      put offset(pWord, tLine) into tAt
      repeat while tAt > 0
         put char tAt - 1 of tLine into tBefore
         put char tAt + the number of chars of pWord of tLine into tAfter
         if (tAt is 1 or tBefore is not among the chars of tLetters) and \
               (tAfter is empty or tAfter is not among the chars of tLower) then
            return char 1 to 100 of tLine
         end if
         put offset(pWord, tLine, tAt) into tNext
         if tNext is 0 then exit repeat
         add tNext to tAt
      end repeat
   end repeat
   return empty
end tourLineWith

-- Whether a user sees the control: it and the groups it is in are shown,
-- and some of it is inside each of those groups (which clip what they
-- hold) and inside the window
function tourShown pControl, pWidth, pHeight
   local tObject, tRect
   put the rect of pControl into tRect
   if not tourMeets(tRect, 0 & comma & 0 & comma & pWidth & comma & pHeight) then return false
   put pControl into tObject
   repeat while word 1 of tObject is among the items of "button,field,group,graphic,image,scrollbar,player,EPS"
      if not the visible of tObject then return false
      if word 1 of tObject is "group" and not tourMeets(tRect, the rect of tObject) then return false
      -- its owner's long id: the rest of its own ("button id 12 of ...")
      put word 5 to -1 of tObject into tObject
   end repeat
   return true
end tourShown

-- Whether two rects share some pixels
function tourMeets pA, pB
   return item 1 of pA < item 3 of pB and item 1 of pB < item 3 of pA and \
         item 2 of pA < item 4 of pB and item 2 of pB < item 4 of pA
end tourMeets

-- A margin of a field or button: 1 left, 2 top, 3 right, 4 bottom
function tourMargin pObject, pSide
   local tMargins
   put the margins of pObject into tMargins
   if the number of items of tMargins < 4 then return item 1 of tMargins
   return item pSide of tMargins
end tourMargin

-- A control's name and number, as its card has it, for the log
function tourControlName pControl
   return word 1 of pControl && quote & the short name of pControl & quote && "(" & the number of pControl & ")"
end tourControlName

function tourFileName pText
   local tName, tChar
   repeat for each char tChar in toLower(pText)
      if tChar is among the chars of "abcdefghijklmnopqrstuvwxyz0123456789" then
         put tChar after tName
      else if tChar is "&" then
         put "-and-" after tName
      else if tName is not empty and char -1 of tName is not "-" then
         put "-" after tName
      end if
   end repeat
   replace "--" with "-" in tName
   if char -1 of tName is "-" then delete char -1 of tName
   return tName
end tourFileName

command tourWait pMilliseconds
   wait pMilliseconds milliseconds with messages
end tourWait

command tourRecord pLine
   put textEncode(pLine & lf, "UTF-8") after URL ("binfile:" & sLog)
end tourRecord

function tourJoin pText
   replace return with " | " in pText
   return pText
end tourJoin
