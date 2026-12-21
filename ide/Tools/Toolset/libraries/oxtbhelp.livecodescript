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
--   Start Center, Dictionary, User Guide   the IDE's own, as before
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

constant kWebsite = "https://sethmorrowsoftware.github.io/OXTB7/"
constant kRepository = "https://github.com/SethMorrowSoftware/OXTB7"
constant kForums = "https://www.openxtalk.org/forum/"

-- The menu's text: one item a line, "label/|tag" (no shortcut key), "-"
-- for a line between items. About OXTB7 is last, where the engine finds
-- the About item on macOS and moves it, with the line above it, to the
-- application menu.
function oxtbHelpMenu
   local tMenu
   put "Start Center/|Start Center" & return after tMenu
   put "Dictionary/|Dictionary" & return after tMenu
   put "User Guide/|User Guide" & return after tMenu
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
         return "document" & tab & revEnvironmentDocumentationPath() & "/pdf/the IDE User Guide.pdf"
      case "Forums"
         return "url" & tab & kForums
      case "Website"
         return "url" & tab & kWebsite
      case "Report a Bug"
         return "url" & tab & kRepository & "/issues"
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
