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
-- start on Getting Started and gives its pages OXTB7's words, and its
-- pages ask here which of their stacks they can open (oxtbResourceOffer,
-- oxtbResourceFind). See "The Resource Center".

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
   try
      oxtbResourceCenterPageWords tStack
   end try
   try
      oxtbResourceCenterButtonWords tStack
   end try
end oxtbResourceCenterSetup

-- The samples' push buttons, option menus and combo boxes (in each page's
-- group "Example") are drawn with the system's face, which is dark while
-- the IDE is dark, and took the stack's dark grey words: dark on dark.
-- While the IDE is dark they take the IDE's own colour for words (Home's,
-- the system's, light), or in the Dark look, whose faces are the page's
-- white, the page's dark grey; while it is light, the stack's, as before. A
-- button with a colour of its own (its face or its words, as none is
-- saved with one) is left as it is.
function oxtbResourceCenterFaced pButton
   if the backgroundColor of pButton is not empty then return false
   switch the style of pButton
      case "standard"
      case "default"
      case "rectangle"
      case "roundrect"
      case "shadow"
         return true
      case "menu"
         return the menuMode of pButton is among the items of "option,comboBox"
   end switch
   return false
end oxtbResourceCenterFaced

command oxtbResourceCenterButtonWords pStack
   local tDark, tColour, tCard, tGroup, tButton
   put false into tDark
   try
      put value("oxtbIdeDark()", stack "oxtbToolbar") into tDark
   end try
   if tDark is true and the lookAndFeel is "Dark" then
      -- the Dark look (the dark IDE's on Windows and macOS) draws no
      -- system face: it fills a button with the colour it inherits, the
      -- page's white, and takes no words' colour from an owner. The
      -- IDE's light words were white on white there ("Populate Menu..."
      -- was a blank box); the button is given the page's own
      put kRcTextColour into tColour
   else if tDark is true then
      put "255,255,255" into tColour
      try
         if there is a stack "Home" then put the effective foregroundColor of stack "Home" into tColour
      end try
   end if
   repeat with tCard = 1 to the number of cards of pStack
      if there is not a group "Example" of card tCard of pStack then next repeat
      put the long id of group "Example" of card tCard of pStack into tGroup
      repeat with tButton = 1 to the number of buttons of tGroup
         if oxtbResourceCenterFaced(the long id of button tButton of tGroup) then
            set the foregroundColor of button tButton of tGroup to tColour
         end if
      end repeat
   end repeat
end oxtbResourceCenterButtonWords

-- The Resource Center's pages were written for Revolution, the engine
-- OXTB7 grew from, which named its language Transcript: the sample
-- scripts' ("Remember that in Revolution, menus are implemented as
-- buttons", "Transcript treats everything as text") and the Tutorials',
-- articles RunRev's newsletter printed in 2007 and 2008 ("Revolution has
-- a very simple way of obtaining lists of files"). Their words name
-- OXTB7, the language or the engine by these phrases, a line each, the
-- old words, a tab and the new, styles kept (in each field's htmlText).
-- They are tried in order, case sensitive, so a longer phrase is changed
-- before the word in it: RunRev for the company, its newsletter and its
-- mailing list (the rna prefix of the externals articles still stands
-- for RunRev Newsletter Article), the engine for a Revolution version
-- that OXTB7 has no number for, OXTB7's own names for its folder, its
-- program, the Dictionary and the Message Box, and OXTB7 for the rest,
-- and for Rev where it is short for Revolution. A library keeps its name
-- (RevDB, RevZip, revBrowser), and so does RunRev's logo.
-- Only words are changed, never a tag: a link's address keeps its
-- revolution (sonsothunder.com's tips are under /devres/revolution/).
function oxtbResourceCenterPhrases
   local tPhrases
   put "Runtime Revolution" & tab & "RunRev" & return after tPhrases
   put "Revolution mailing list" & tab & "RunRev mailing list" & return after tPhrases
   put "Revolution Newsletter Article" & tab & "RunRev Newsletter Article" & return after tPhrases
   put "Revolution newsletter" & tab & "RunRev newsletter" & return after tPhrases
   put "our very own Revolution User Forums" & tab & "the OpenXTalk forums" & return after tPhrases
   put "Revolution tips, tricks and tutorials" & tab & "xTalk tips, tricks and tutorials" & return after tPhrases
   put "Revolution Word Finder" & tab & "Word Finder" & return after tPhrases
   put "the Revolution Documentation" & tab & "the Dictionary" & return after tPhrases
   put "the Revolution dictionary" & tab & "the Dictionary" & return after tPhrases
   put "your Revolution message box" & tab & "the Message Box" & return after tPhrases
   put "the Revolution Front Scripts" & tab & "the front scripts" & return after tPhrases
   put "the Revolution Back Scripts" & tab & "the back scripts" & return after tPhrases
   put "Revolution Media" & tab & "OXTB7" & return after tPhrases
   put "At least Revolution 2.9-dp-1 (Beta 8)" & tab & "OXTB7" & return after tPhrases
   put "Revolution 2.8" & tab & "OXTB7" & return after tPhrases
   put "Revolution 2.7.x (any edition should do)" & tab & "OXTB7" & return after tPhrases
   put "Revolution 2.7.x" & tab & "version 2.7 or later of the engine" & return after tPhrases
   put "in Revolution 2.7" & tab & "in version 2.7 of the engine" & return after tPhrases
   put "any Revolution version and edition" & tab & "any version of the engine" & return after tPhrases
   put "any Revolution version" & tab & "any version of the engine" & return after tPhrases
   put "the version of Revolution you" & tab & "the copy of OXTB7 you" & return after tPhrases
   put "versions of Revolution" & tab & "versions of the engine" & return after tPhrases
   put "Revolution.exe" & tab & "oxtb7.exe" & return after tPhrases
   put "My Revolution" & tab & "My OXTB" & return after tPhrases
   put "a Revolution external" & tab & "an external" & return after tPhrases
   put "Revolution externals" & tab & "externals" & return after tPhrases
   put "Revolution Stacks" & tab & "OXTB7 stacks" & return after tPhrases
   put "a (Revolution)" & tab & "an (OXTB7)" & return after tPhrases
   put "causes revolution to" & tab & "causes the engine to" & return after tPhrases
   put "normal revolution object" & tab & "normal OXTB7 objects" & return after tPhrases
   put "clipping in revolution" & tab & "clipping in OXTB7" & return after tPhrases
   put "easily in Rev?" & tab & "easily in OXTB7?" & return after tPhrases
   put "your Rev image" & tab & "your image" & return after tPhrases
   put "a Revolution message" & tab & "a built-in message" & return after tPhrases
   put "The Revolution engine" & tab & "The engine" & return after tPhrases
   put "a Revolution " & tab & "an OXTB7 " & return after tPhrases
   put "A Revolution " & tab & "An OXTB7 " & return after tPhrases
   put "certain Transcript functions" & tab & "certain functions" & return after tPhrases
   put "a Transcript synonym" & tab & "a synonym" & return after tPhrases
   put "Transcript" & tab & "OXTB7" & return after tPhrases
   put "Revolution" & tab & "OXTB7" after tPhrases
   return tPhrases
end oxtbResourceCenterPhrases

-- pText, a field's htmlText, with the phrases' new words in its words
-- and its tags as they were: each part after a "<" is a tag up to its
-- ">", then words
function oxtbResourceCenterPageText pText
   local tPhrases, tPart, tTag, tOut, tFirst
   put oxtbResourceCenterPhrases() into tPhrases
   put true into tFirst
   set the itemDelimiter to "<"
   repeat for each item tPart in pText
      if tFirst then
         put oxtbResourceCenterRunText(tPart, tPhrases) into tOut
         put false into tFirst
      else
         put offset(">", tPart) into tTag
         put "<" & char 1 to tTag of tPart & \
               oxtbResourceCenterRunText(char tTag + 1 to -1 of tPart, tPhrases) after tOut
      end if
   end repeat
   return tOut
end oxtbResourceCenterPageText

-- pText, words with no tag, with the phrases' new words
function oxtbResourceCenterRunText pText, pPhrases
   local tPhrase
   set the caseSensitive to true
   if not oxtbResourceCenterNamesOld(pText) then return pText
   set the itemDelimiter to tab
   repeat for each line tPhrase in pPhrases
      replace item 1 of tPhrase with item 2 of tPhrase in pText
   end repeat
   return pText
end oxtbResourceCenterRunText

-- Whether pText has words a phrase may change: Revolution, its short
-- name Rev (as in "use them really easily in Rev?", and in RevDB, which
-- keeps its name), a lowercase revolution, or Transcript
function oxtbResourceCenterNamesOld pText
   set the caseSensitive to true
   return "Rev" is in pText or "revolution" is in pText or "Transcript" is in pText
end oxtbResourceCenterNamesOld

-- Each page's words are in its group "mainContent" (the list is in a
-- group every page has). A field is set only when its words change, so a
-- second time changes nothing.
command oxtbResourceCenterPageWords pStack
   local tCard, tGroup, tField, tHtml, tNew
   repeat with tCard = 1 to the number of cards of pStack
      if there is not a group "mainContent" of card tCard of pStack then next repeat
      put the long id of group "mainContent" of card tCard of pStack into tGroup
      repeat with tField = 1 to the number of fields of tGroup
         if not oxtbResourceCenterNamesOld(the text of field tField of tGroup) then next repeat
         put the htmlText of field tField of tGroup into tHtml
         put oxtbResourceCenterPageText(tHtml) into tNew
         if tNew is not tHtml then set the htmlText of field tField of tGroup to tNew
      end repeat
   end repeat
end oxtbResourceCenterPageWords

-- The Tutorials' and Sample Projects' pages offered each page's stack
-- (and on some a video or a PDF) as a download from RunRev's servers
-- (revonline.runrev.com), which are gone: the download failed, and the
-- Resource Center then tried to open the file it had not got. A stack
-- that comes with OXTB7, in its Resources folder, opens from there, as the
-- Start Center's samples do; a file downloaded before, into the user
-- folder's Resources, opens from there as before; and a page whose file
-- is in neither offers none. The stacks that come with OXTB7: a page's
-- file (its tag), a tab and the file in Resources, a line each.
function oxtbResourceCenterStacks
   local tStacks
   put "internet_chat.rev" & tab & "Sample Projects/Internet Chat.rev" & return after tStacks
   put "simple_calculator.rev" & tab & "Sample Projects/Simple Calculator.rev" & return after tStacks
   put "video_capture.rev" & tab & "Sample Projects/Video Capture.rev" & return after tStacks
   put "bouncy.rev" & tab & "Sample Projects/Bouncy.rev" & return after tStacks
   put "browser_sampler.rev" & tab & "Examples/Browser Sampler.rev" & return after tStacks
   put "sqlite_sampler.rev" & tab & "Examples/SQLite Sampler.rev" after tStacks
   return tStacks
end oxtbResourceCenterStacks

-- The file of a page's resource of type pType (stack, pdf or video) and
-- tag pTag, as the result: the file that comes with OXTB7, or where the
-- Resource Center downloaded it to (resourceGetFolder and
-- resourceLocalFilename, the stack's own), there or not
command oxtbResourceFind pType, pTag
   local tStack, tFolder, tName
   if pType is "stack" then
      set the itemDelimiter to tab
      repeat for each line tStack in oxtbResourceCenterStacks()
         if item 1 of tStack is pTag then
            put revEnvironmentResourcesPath(item 2 of tStack) into tName
            if there is a file tName then return tName
         end if
      end repeat
   end if
   switch pType
      case "stack"
         put "Tutorials" into tFolder
         break
      case "pdf"
      case "video"
         put "Video Tutorials" into tFolder
         break
      default
         return empty
   end switch
   put pTag into tName
   set the itemDelimiter to "."
   if the number of items of tName > 1 then delete the last item of tName
   switch pType
      case "pdf"
         put ".pdf" after tName
         break
      case "video"
         put ".avi" after tName
         break
      default
         put ".rev" after tName
   end switch
   put revEnvironmentUserResourcesPath(tFolder, false) into tFolder
   if tFolder is empty then return empty
   return tFolder & slash & tName
end oxtbResourceFind

-- The type of the resource a page offers, as the result: pType, or empty
-- when the page cannot open it (a page shows no button for an empty one)
command oxtbResourceOffer pType, pTag
   if pType is empty then return empty
   if pType is "script" or pTag is "userguide" then return pType
   oxtbResourceFind pType, pTag
   if the result is not empty and there is a file the result then return pType
   return empty
end oxtbResourceOffer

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
-- light bars. While it is dark the bars and the header's gradient are
-- drawn inverted (their ink notSrcCopy), the same gradients dark; while it
-- is light, with srcCopy, the ink they were saved with. (A column's own
-- gradient is the grid's to colour, and is drawn as it is: see
-- oxtbDictionarySortedHeader. This looked for them among the header's 129
-- controls each time that the window opened.)
command oxtbDictionaryBars pDark
   local tCard, tObjects, tObject
   put the long id of card "Index" of stack kDictionary into tCard
   if there is an image "toolbar-backing" of tCard then put the long id of image "toolbar-backing" of tCard & return after tObjects
   if there is an image "Footbar" of tCard then put the long id of image "Footbar" of tCard & return after tObjects
   if there is a graphic "dgBackground" of group "dgHeaderMask" of group "Grid" of tCard then
      put the long id of graphic "dgBackground" of group "dgHeaderMask" of group "Grid" of tCard & return after tObjects
   end if
   repeat for each line tObject in tObjects
      if pDark then
         set the ink of tObject to "notSrcCopy"
      else
         set the ink of tObject to "srcCopy"
      end if
   end repeat
end oxtbDictionaryBars

-- The column the list is sorted by has a gradient of its own under its
-- label, a pale blue (the grid's "header background hilite color"). The
-- data grid makes each column's header anew, with that gradient, whenever
-- it lays its columns out (as the window opens, after a search), so an
-- ink set on one is lost: in a dark IDE the sorted column showed pale
-- blue under its white label. While the IDE is dark the grid's gradient
-- is a dark blue; while it is light, the one it was saved with. A
-- gradient that is neither (someone's own) is left.
constant kDictionarySortedLight = "194,207,221/125,147,148"
constant kDictionarySortedDark = "62,78,98/42,54,70"

command oxtbDictionarySortedHeader pDark
   local tGrid, tNow, tWanted
   put the long id of group "Grid" of card "Index" of stack kDictionary into tGrid
   put the dgProps["header background hilite color"] of tGrid into tNow
   if tNow is an array then exit oxtbDictionarySortedHeader
   replace return with "/" in tNow
   if pDark then
      put kDictionarySortedDark into tWanted
   else
      put kDictionarySortedLight into tWanted
   end if
   if tNow is tWanted then exit oxtbDictionarySortedHeader
   if tNow is not among the items of (kDictionarySortedLight & comma & kDictionarySortedDark) then exit oxtbDictionarySortedHeader
   replace "/" with return in tWanted
   set the dgProp["header background hilite color"] of tGrid to tWanted
end oxtbDictionarySortedHeader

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
   try
      oxtbDictionarySortedHeader oxtbDictionaryDark()
   end try
   repeat for each item tCard in kDictionaryNotesCards
      try
         if there is a group "Comment Viewer" of card tCard of stack kDictionary then
            hide group "Comment Viewer" of card tCard of stack kDictionary
         end if
      end try
   end repeat
   -- The IDE's front script notes where the controls of a stack that opens
   -- are, for the geometry manager (revCacheGeometry), going through all of
   -- them. The Dictionary lays itself out (resizeStack), and has none that
   -- the geometry manager moves; this is how that note is found up to date.
   set the cREVGeometryCache["stackID"] of stack kDictionary to the id of stack kDictionary
end oxtbDictionarySetup
