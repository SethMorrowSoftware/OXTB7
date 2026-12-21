script "oxtbhelp"

-- OXTB7: the Help menu, OXTB7's own.
--
-- The menu bar window's (revMenubar) buildHelpMenu asks this library for
-- the menu's items (oxtbHelpBuildMenu) and its button "Help" hands every
-- choice here (oxtbHelpMenuPick), after the revHookObjectEditorMenuPick
-- hook that plugins and the updater use. Before, the menu was OXT Lite
-- 7's cut of LiveCode 7.1.4's: "More Information..." opened the About
-- box, Release Notes opened LiveCode 7.1.4's and no item began with
-- "About", so on macOS the application menu's "About OXTB7" showed the
-- system's plain panel. Now:
--
--   Start Center, Dictionary              the IDE's own, as before
--   User Guide                             OXTB7's guide to the IDE
--                                          (Documentation/guide), in the
--                                          system's web browser, or on
--                                          GitHub when it is not there;
--                                          it was Revolution 4.5's PDF
--                                          of 2010
--   Resource Center                        the IDE's tutorials, sample
--                                          scripts and projects, which
--                                          OXT Lite 7's menu had left out
--   Forums                                 the OpenXTalk forums
--   OXTB7 Website                          OXTB7's site, with the downloads
--   Report a Bug                           OXTB7's issues on GitHub
--   Release Notes                          OXTB7's releases on GitHub
--   LiveCode 7.1.4 Release Notes           the PDF that came with 7.1.4
--   License                                License Agreement.txt
--   Check for Updates                      OXTB7's updater (when installed)
--   About OXTB7                            the About box; on macOS it is
--                                          the application menu's About
--
-- The tags LiveCode 7.1.4 and OXT Lite 7 gave their items still work when
-- a script picks them (oxtbHelpAction): "More Information...", "About",
-- "Dictionary", "API", "License Agreement", "Update" and the others that
-- lead somewhere OXTB7 has. The ones that only led to LiveCode Ltd's
-- pages (Buy, Support, Relicense, Tutorials...) do nothing.
--
-- The Start Center (palettes/revstartcenter.livecode) is OXTB7's too: its
-- preOpenStack sends oxtbStartCenterSetup here, which gives its links
-- OXTB7's words and pictures, and its launchResource hands every link but
-- the sample projects to oxtbStartCenterLaunch, which opens what the Help
-- menu's item of the same tag opens. See "The Start Center" below.
--
-- So is the Resource Center (palettes/revresourcecenter.rev): its
-- preOpenStack sends oxtbResourceCenterSetup here, which opens a first
-- start on Getting Started and gives its Getting Started and User Guide
-- pages OXTB7's words. See "The Resource Center".

constant kWebsite = "https://sethmorrowsoftware.github.io/OXTB7/"
constant kRepository = "https://github.com/SethMorrowSoftware/OXTB7"
constant kForums = "https://www.openxtalk.org/forum/"
-- The User Guide as GitHub shows it, for a copy of OXTB7 whose Toolset
-- came from Check for Updates (which brings the Toolset, not the
-- Documentation folder) before the guide was in its download
constant kUserGuideOnline = "https://github.com/SethMorrowSoftware/OXTB7/blob/main/ide/Tools/Documentation/guide/user-guide.md"

-- The menu's text: one item a line, "label/|tag" (no shortcut key), "-"
-- for a line between items. About OXTB7 is last, where the engine finds
-- the About item on macOS and moves it, with the line above it, to the
-- application menu.
function oxtbHelpMenu
   local tMenu
   put "Start Center/|Start Center" & return after tMenu
   put "Dictionary/|Dictionary" & return after tMenu
   put "User Guide/|User Guide" & return after tMenu
   put "Resource Center/|Resource Center" & return after tMenu
   put "-" & return after tMenu
   put "Forums/|Forums" & return after tMenu
   put "OXTB7 Website/|Website" & return after tMenu
   put "Report a Bug/|Report a Bug" & return after tMenu
   put "-" & return after tMenu
   put "Release Notes/|Release Notes" & return after tMenu
   put "LiveCode 7.1.4 Release Notes/|LiveCode Release Notes" & return after tMenu
   put "License/|License" & return after tMenu
   if oxtbHelpHasUpdater() then
      put "-" & return after tMenu
      put "Check for Updates/|oxtCheckForUpdates" & return after tMenu
   end if
   put "-" & return after tMenu
   put "About OXTB7/|About" after tMenu
   return tMenu
end oxtbHelpMenu

-- The same, for revMenubar's buildHelpMenu, which gets it from the result
command oxtbHelpBuildMenu
   return oxtbHelpMenu()
end oxtbHelpBuildMenu

-- What a choice does, as "<kind><tab><what>", or empty for a choice that
-- does nothing. pWhich is the item's tag (or its label, for an item with
-- none), and for a submenu "<item>|<subitem>"; only its first item counts.
-- The kinds:
--   about            the About box (stack revAbout)
--   command          an IDE command, named
--   document         a file of the IDE, by its path
--   folder           a folder of the IDE, by its path
--   url              a web page
--   updates          OXTB7's updater
function oxtbHelpAction pWhich
   set the itemDelimiter to "|"
   switch item 1 of pWhich
      case "About"
      case "About OXTB7"
      case "About LiveCode"
      case "More Information..."
         return "about"
      case "Start Center"
         return "command" & tab & "revIDEShowStartCenter"
      case "Dictionary"
      case "API"
         return "command" & tab & "revIDEShowDictionary"
      case "Resource Center"
         return "command" & tab & "revIDEShowResourceCenter"
      case "Search"
         return "command" & tab & "revIDEShowSearchEngine"
      case "User Guide"
         if there is a file oxtbUserGuideFile() then return "document" & tab & oxtbUserGuideFile()
         return "url" & tab & kUserGuideOnline
      case "Forums"
         return "url" & tab & kForums
      case "Website"
         return "url" & tab & kWebsite
      case "Report a Bug"
         return "url" & tab & kRepository & "/issues"
      case "Source Code"
         return "url" & tab & kRepository
      case "Release Notes"
         return "url" & tab & kRepository & "/releases"
      case "LiveCode Release Notes"
         return "document" & tab & revEnvironmentToolsPath() & "/Release Notes.pdf"
      case "License"
      case "License Agreement"
         return "document" & tab & revEnvironmentToolsPath() & "/License Agreement.txt"
      case "Resources"
         return "folder" & tab & revEnvironmentToolsPath() & "/Resources"
      case "oxtCheckForUpdates"
      case "Check for Updates"
      case "Check for Updates..."
      case "Update"
         return "updates"
   end switch
   return empty
end oxtbHelpAction

-- OXTB7's User Guide: a page of the IDE's documentation, made from
-- guide/user-guide.md by tools/user_guide.py
function oxtbUserGuideFile
   return revEnvironmentDocumentationPath() & "/guide/index.html"
end oxtbUserGuideFile

-- A choice from the Help menu: does what oxtbHelpAction says
command oxtbHelpMenuPick pWhich
   local tAction, tWhat
   put oxtbHelpAction(pWhich) into tAction
   set the itemDelimiter to tab
   put item 2 to -1 of tAction into tWhat
   switch item 1 of tAction
      case "about"
         modeless "revAbout"
         break
      case "command"
         oxtbHelpCommand tWhat
         break
      case "document"
      case "folder"
         oxtbHelpOpen tWhat
         break
      case "url"
         launch url tWhat
         break
      case "updates"
         oxtbHelpCheckForUpdates
         break
   end switch
end oxtbHelpMenuPick

private command oxtbHelpCommand pCommand
   switch pCommand
      case "revIDEShowStartCenter"
         revIDEShowStartCenter
         break
      case "revIDEShowDictionary"
         revIDEShowDictionary
         break
      case "revIDEShowResourceCenter"
         revIDEShowResourceCenter
         break
      case "revIDEShowSearchEngine"
         revIDEShowSearchEngine
         break
   end switch
end oxtbHelpCommand

-- A file or folder of the IDE, in the program the system opens it with.
-- One that is missing says so, instead of nothing happening.
private command oxtbHelpOpen pPath
   if there is a file pPath or there is a folder pPath then
      launch document pPath
   else
      set the itemDelimiter to slash
      answer warning "This copy of OXTB7 has no" && quote & item -1 of pPath & quote & "." & return & return & \
            "It should be in" && item 1 to -2 of pPath & "."
   end if
end oxtbHelpOpen

-- The updater (updates/oxtUpdater.livecodescript) answers the menu's
-- Check for Updates itself, through revHookObjectEditorMenuPick; this
-- only runs when it is not loaded.
private command oxtbHelpCheckForUpdates
   if oxtbHelpHasUpdater() then
      try
         get the name of stack (oxtbHelpUpdaterFile())
         send "oxtRunUpdateCheck" to stack "oxtUpdater"
         exit oxtbHelpCheckForUpdates
      catch tError
      end try
   end if
   answer warning "OXTB7's updater is not in this copy of OXTB7." & return & return & \
         "New versions are on" && kWebsite
end oxtbHelpCheckForUpdates

private function oxtbHelpUpdaterFile
   return revEnvironmentToolsetPath() & "/updates/oxtUpdater.livecodescript"
end oxtbHelpUpdaterFile

function oxtbHelpHasUpdater
   return there is a file oxtbHelpUpdaterFile()
end oxtbHelpHasUpdater

--------------------------------------------------------- The Start Center

-- LiveCode 7.1.4's Start Center linked to its own pages (an introduction
-- video, LiveCode University, RevOnline...), all gone now, in its
-- edition's green. Its eight links keep their places and their groups'
-- names, which its launchResource is sent; each now shows and opens one
-- of OXTB7's. The Start Center colours its pictures and links with
-- revCore's ideCoreEditionColour, which now returns the colour of the
-- look chosen in Preferences (oxtbAccent).
-- OXT Lite 7's preOpenStack called setStackTheme, which no library of OXT
-- Lite 7 or OXTB7 has, so the Start Center stopped before its card's
-- preOpenCard: it showed no logo, the recent stacks of the machine it
-- was saved on, and "Show on startup" as saved. It calls
-- oxtbStartCenterSetup instead, in a try.

constant kStartCenter = "revStartCenter"
constant kIconStack = "revIcons"
constant kIconPrefix = "oxtbStart "

-- The links, one a line: the group's name, the title, the line under it
-- (Getting Started's have one), the picture (resources/startcenter/
-- <picture>.png, drawn by tools/branding/draw_startcenter.py) and the Help
-- menu's tag for what it opens (oxtbHelpAction), tab between them
function oxtbStartCenterLinks
   local tLinks
   -- Getting Started
   put "intro_video" & tab & "Welcome to OXTB7" & tab & "OpenXTalk Beyond 7 on the web" & tab & "welcome" & tab & "Website" & return after tLinks
   put "beginners_guide" & tab & "User Guide" & tab & "Your first stack, and every window" & tab & "user-guide" & tab & "User Guide" & return after tLinks
   put "first_app" & tab & "What's New" & tab & "The notes of every OXTB7 release" & tab & "whats-new" & tab & "Release Notes" & return after tLinks
   put "university" & tab & "Dictionary" & tab & "Every command, function and property" & tab & "dictionary" & tab & "Dictionary" & return after tLinks
   -- Resources
   put "tutorials" & tab & "Check for Updates" & tab & empty & tab & "updates" & tab & "oxtCheckForUpdates" & return after tLinks
   put "sample_stacks" & tab & "Report a Bug" & tab & empty & tab & "report-bug" & tab & "Report a Bug" & return after tLinks
   put "forum" & tab & "Community Forum" & tab & empty & tab & "forum" & tab & "Forums" & return after tLinks
   put "dictionary" & tab & "Source Code" & tab & empty & tab & "source" & tab & "Source Code" after tLinks
   return tLinks
end oxtbStartCenterLinks

-- The line of oxtbStartCenterLinks for the group pName, or empty
function oxtbStartCenterLink pName
   local tLink
   set the itemDelimiter to tab
   repeat for each line tLink in oxtbStartCenterLinks()
      if item 1 of tLink is pName then return tLink
   end repeat
   return empty
end oxtbStartCenterLink

-- Sent by the Start Center's preOpenStack: each link's words and picture.
-- Only the stack in memory changes; it is never saved. Whatever fails
-- leaves the rest as the stack has it.
command oxtbStartCenterSetup
   local tLink, tIcon
   if there is no stack kStartCenter then exit oxtbStartCenterSetup
   set the itemDelimiter to tab
   lock screen
   repeat for each line tLink in oxtbStartCenterLinks()
      try
         oxtbStartCenterWords item 1 of tLink, item 2 of tLink, item 3 of tLink
         put oxtbStartCenterImage(item 4 of tLink) into tIcon
         if tIcon is not 0 then
            set the icon of button (item 1 of tLink) of card "menu" of stack kStartCenter to tIcon
         end if
      catch tError
      end try
   end repeat
   try
      oxtbStartCenterTitles
   end try
   unlock screen
end oxtbStartCenterSetup

-- The four titles (Projects, Getting Started...) are LiveCode's light
-- grey, made for its white Start Center: on the IDE's light grey they
-- could hardly be read. A slate grey while the IDE is light; the old grey
-- while it is dark (the toolbar library's oxtbIdeDark), where it reads.
constant kStartCenterTitles = "projects title,getting started title,resources title,samples title"
constant kTitleLight = "100,116,139"
constant kTitleDark = "192,192,192"
function oxtbStartCenterTitleColour
   local tDark
   put false into tDark
   try
      put value("oxtbIdeDark()", stack "oxtbToolbar") into tDark
   end try
   if tDark is true then return kTitleDark
   return kTitleLight
end oxtbStartCenterTitleColour

private command oxtbStartCenterTitles
   local tColour, tField
   put oxtbStartCenterTitleColour() into tColour
   repeat for each item tField in kStartCenterTitles
      set the textColor of field tField of card "menu" of stack kStartCenter to tColour
   end repeat
   set the foregroundColor of card "menu" of stack kStartCenter to oxtbStartCenterWordsColour()
end oxtbStartCenterTitles

-- The rest of its words (each link's, the samples', the recent stacks,
-- "Open..." and "Show on startup") take its card's mid grey, made for a
-- white window: on the dark IDE's dark grey they were dim, 68 of 255 apart
-- in lightness (the screenshot tour's INK). A light grey while the IDE is
-- dark; the card's own grey, as the stack has it, while it is light.
constant kWordsLight = "111,111,111"
constant kWordsDark = "176,176,176"
function oxtbStartCenterWordsColour
   local tDark
   put false into tDark
   try
      put value("oxtbIdeDark()", stack "oxtbToolbar") into tDark
   end try
   if tDark is true then return kWordsDark
   return kWordsLight
end oxtbStartCenterWordsColour

-- A link's words: its field's first line the title, its second the line
-- under it. Putting text into a line keeps that line's style (Getting
-- Started's titles are bold and larger).
private command oxtbStartCenterWords pName, pTitle, pLine
   put pTitle into line 1 of field (pName && "label") of card "menu" of stack kStartCenter
   if pLine is not empty then
      put pLine into line 2 of field (pName && "label") of card "menu" of stack kStartCenter
   end if
end oxtbStartCenterWords

-- The ID of the image showing resources/startcenter/<pName>.png, made in
-- stack revIcons the first time, as the toolbar's are
-- (oxtbtoolbar.livecodescript); 0 when there is no such file. Its
-- @extra-high and @ultra-high files are the engine's to choose.
function oxtbStartCenterImage pName
   local tName, tFile, tOldStack, tImage
   put kIconPrefix & pName into tName
   if there is an image tName of card 1 of stack kIconStack then
      return the short id of image tName of card 1 of stack kIconStack
   end if
   put oxtbHelpResources() & "startcenter/" & pName & ".png" into tFile
   if there is no file tFile then return 0
   put the defaultStack into tOldStack
   lock messages
   set the defaultStack to kIconStack
   create invisible image tName
   put it into tImage
   set the defaultStack to tOldStack
   set the filename of tImage to tFile
   unlock messages
   return the short id of tImage
end oxtbStartCenterImage

-- The Toolset's resources folder, with a slash at its end
private function oxtbHelpResources
   local tPath
   put the filename of me into tPath
   set the itemDelimiter to slash
   -- .../Toolset/libraries/oxtbhelp.livecodescript -> .../Toolset/
   delete item -2 to -1 of tPath
   return tPath & "/resources/"
end oxtbHelpResources

-- Sent by the Start Center's launchResource for a link (not a sample
-- project): opens what the Help menu's item opens
command oxtbStartCenterLaunch pName
   local tLink
   put oxtbStartCenterLink(pName) into tLink
   if tLink is empty then exit oxtbStartCenterLaunch
   set the itemDelimiter to tab
   oxtbHelpMenuPick item 5 of tLink
end oxtbStartCenterLaunch

-- The colour of the look chosen in Preferences > Appearance (the toolbar
-- library's oxtbLook): the accents of tools/branding/draw_toolbar.py.
-- revCore's ideCoreEditionColour returns it, for the Start Center's
-- pictures and links; LiveCode 7.1.4 returned its Community edition's
-- green, which OXTB7 has no other use for.
function oxtbAccent
   local tLook
   try
      put value("oxtbLook()", stack "oxtbToolbar") into tLook
   end try
   switch tLook
      case "beyond"
         return "124,58,237"
      case "beyond-orange"
      case "orange"
      case "classic"
         return "255,119,0"
      case "beyond-blue"
      case "blue"
         return "47,111,214"
      case "beyond-graphite"
      case "graphite"
         return "110,120,136"
   end switch
   -- hunter green: the default look's, and its green ones'
   return "53,138,81"
end oxtbAccent

--------------------------------------------------------- The Resource Center

-- LiveCode 7.1.4's Getting Started page sent users to its lessons portal
-- (lessons.runrev.com, gone; its link goes to openxtalk.org since a patch
-- of the stack), and its User Guide page offered a printed copy from
-- LiveCode's store, gone too. The two pages' words, by the ids of their
-- fields: each card's field "Field".
constant kResourceCenter = "revResourceCenter"
constant kRcGettingStartedField = 563246
constant kRcUserGuideField = 779515

-- The page a first start opens on. With no page kept in the preferences
-- the stack stayed on the card it was saved on, a sample script about
-- Revolution, under the list's hilite of the card it was saved from
-- (Sample Projects). Its preferences keep the page by its card's name and
-- the list's hilite by its branch's id, the base64 of the MD5 of the
-- branch's name and its two other lines (branchCreateId).
constant kRcFirstCard = "GettingStarted"
constant kRcFirstBranch = "Getting Started0"

function oxtbResourceCenterFirstTree
   return base64Encode(md5Digest(kRcFirstBranch))
end oxtbResourceCenterFirstTree

function oxtbResourceCenterWords pPage
   switch pPage
      case "GettingStarted"
         return "The OpenXTalk community is the place to ask, learn and share:"
      case "UserGuide"
         return "Help > User Guide opens OXTB7's User Guide in your web browser: " & \
               "your first stack, the IDE's windows, menus and tools, and how to " & \
               "build standalone applications. Launch PDF, below, opens the longer " & \
               "guide of the engine OXTB7 grew from, written in 2010, for more on the language."
   end switch
   return empty
end oxtbResourceCenterWords

-- The Resource Center is drawn light (a light list, white pages) and its
-- words took the IDE's text colour, which is light while the IDE is dark:
-- light grey on light grey, white on white. Its words are this colour.
constant kRcTextColour = "34,34,34"

-- Sent by the Resource Center's preOpenStack, after it loads its
-- preferences: the page a first start opens on, the colour of its words,
-- and each page's words. A page that is not there is left as it is.
command oxtbResourceCenterSetup
   local tStack
   if there is not a stack kResourceCenter then exit oxtbResourceCenterSetup
   put the long id of stack kResourceCenter into tStack
   try
      if revDocumentationPrefGet("lastCard") is empty and revDocumentationPrefGet("resourceTree") is empty then
         revDocumentationPrefSet "lastCard", kRcFirstCard
         revDocumentationPrefSet "resourceTree", oxtbResourceCenterFirstTree()
      end if
   end try
   try
      if the textColor of tStack is empty then set the textColor of tStack to kRcTextColour
   end try
   try
      set the text of field id kRcGettingStartedField of card "GettingStarted" of tStack to \
            oxtbResourceCenterWords("GettingStarted")
   end try
   try
      set the text of field id kRcUserGuideField of card "UserGuide" of tStack to \
            oxtbResourceCenterWords("UserGuide")
   end try
end oxtbResourceCenterSetup

------------------------------------------------------------ The Dictionary

-- The Dictionary's list (a data grid) takes its rows' colours from the
-- data grid library, whose dark ones (OXT Lite 7's) alternate grey with
-- the navy of a selected row, so that every other entry looked selected.
-- While the IDE is dark its alternate rows are a grey a shade lighter
-- than the others; while it is light, the library's own colour, as before.
-- Only the Dictionary's grid: a user's data grids keep the library's.
constant kDictionary = "revDictionary"
constant kDictionaryDarkAlternate = "78,80,84"

function oxtbDictionaryAlternateRowColour
   if oxtbDictionaryDark() then return kDictionaryDarkAlternate
   return empty
end oxtbDictionaryAlternateRowColour

function oxtbDictionaryDark
   local tDark
   put false into tDark
   try
      put value("oxtbIdeDark()", stack "oxtbToolbar") into tDark
   end try
   return tDark is true
end oxtbDictionaryDark

-- Its toolbar and footer are pictures of a light grey gradient, and its
-- list's header is drawn on light grey gradients (the header's, and each
-- column's own, which shows under the column it is sorted by): while the
-- IDE is dark, the header's light words were on light grey, between two
-- light bars. While it is dark they are drawn inverted (their ink
-- notSrcCopy), the same gradients dark; while it is light, with srcCopy,
-- the ink they were saved with.
command oxtbDictionaryBars pDark
   local tCard, tHeader, tObjects, tObject
   put the long id of card "Index" of stack kDictionary into tCard
   if there is an image "toolbar-backing" of tCard then put the long id of image "toolbar-backing" of tCard & return after tObjects
   if there is an image "Footbar" of tCard then put the long id of image "Footbar" of tCard & return after tObjects
   if there is a group "dgHeaderMask" of group "Grid" of tCard then
      put the long id of group "dgHeaderMask" of group "Grid" of tCard into tHeader
      repeat with i = 1 to the number of controls of tHeader
         if word 1 of the name of control i of tHeader is "graphic" \
               and the short name of control i of tHeader is among the items of "dgBackground,Background" then
            put the long id of control i of tHeader & return after tObjects
         end if
      end repeat
   end if
   repeat for each line tObject in tObjects
      if pDark then
         set the ink of tObject to "notSrcCopy"
      else
         set the ink of tObject to "srcCopy"
      end if
   end repeat
end oxtbDictionaryBars

-- LiveCode's user notes, under each entry: a bar ("User contributed
-- notes", About notes, Add Note) and the notes RunRev's servers kept, which
-- are gone. The viewer (group "Comment Viewer", copied from card
-- "Templates" under each card's entry) is hidden: the template, so a copy
-- made later is hidden too, and the copies made already. Its content
-- groups hide it in place of updating it (tools/branding/patch_stacks.py),
-- so an entry shown no longer asks for its notes. Its custom properties,
-- where the Dictionary keeps the entry shown, are as before.
constant kDictionaryNotesCards = "Templates,Index,Entry Viewer"

-- Sent by the Dictionary's preOpenStack, last
command oxtbDictionarySetup
   local tCard
   if there is not a stack kDictionary then exit oxtbDictionarySetup
   try
      set the dgProp["alternate row color"] of group "Grid" of card "Index" of stack kDictionary \
            to oxtbDictionaryAlternateRowColour()
   end try
   try
      oxtbDictionaryBars oxtbDictionaryDark()
   end try
   repeat for each item tCard in kDictionaryNotesCards
      try
         if there is a group "Comment Viewer" of card tCard of stack kDictionary then
            hide group "Comment Viewer" of card tCard of stack kDictionary
         end if
      end try
   end repeat
end oxtbDictionarySetup
