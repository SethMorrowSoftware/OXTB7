script "oxtb7PreferencesTest"
-- Preferences (revpreferencesgui.rev, as tools/branding/patch_stacks.py
-- leaves it):
--  * the Script Editor pane's two colour menus show the colour's name in
--    the menu (White, Custard Yellow, Other..), not their own names or an
--    RGB triplet;
--  * the Updates pane hides the four "Notify me of ... releases" boxes,
--    which only LiveCode's installer read, and its Check For Updates runs
--    OXTB7's updater (revIDECheckForUpdates in revidelibrary);
--  * Reset All Preferences to Defaults finds the grid size field where it
--    is. (The tour's preferences-reset step clicks it in the whole IDE.)
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/preferences.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut, sUpdateChecks

on startup
   try
      checkPreferences
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

command checkPreferences
   local tStack
   lock messages
   create stack "revPreferences"
   get the name of stack ($OXTB7_TOOLSET & "/palettes/revpreferencesgui.rev")
   put the short name of stack ($OXTB7_TOOLSET & "/palettes/revpreferencesgui.rev") into tStack
   unlock messages
   checkTheColourMenus tStack
   checkTheUpdatesPane tStack
   checkCheckForUpdates
   checkTheLegacyDrivers tStack
   check "the grid size field Reset fills is on the Appearance pane", there is a field "gridSize" of card "Appearance" of stack tStack, true
   check "the General pane has none", there is a field "gridSize" of card "general" of stack tStack, false
end checkPreferences

-- Compatibility: Revolution 2.8.1's database drivers are not downloaded
-- (Download Now fetched a stack from OXT Lite 7's address and ran it), and
-- the pane says why
command checkTheLegacyDrivers pStack
   local tGroup
   put the long id of group "Compatibility" of card "Compatibility" of stack pStack into tGroup
   set the visible of button "Download Now" of tGroup to true
   dispatch "legacyDriversUpdateControls" to tGroup
   check "Compatibility: Download Now is hidden", the visible of button "Download Now" of tGroup, false
   check "Compatibility: and out of the pane", the left of button "Download Now" of tGroup > the right of tGroup, true
   check "Compatibility: there is no address to download from", value("legacyDriversInstallationUrl()", tGroup), empty
   check "Compatibility: the pane says why", "are not offered for download" is in the text of field "Label" of tGroup, true
   check "Compatibility: and so does the text it puts back", "are not offered for download" is in the cLegacyDriversNotPresentText of tGroup, true
   check "Compatibility: the old address is gone", "openxtalk.net" is in the script of tGroup, false
   if the platform is "Linux" then
      check "Compatibility: on Linux the pane is off, as before", the enabled of tGroup, false
   end if
end checkTheLegacyDrivers

command checkTheColourMenus pStack
   local tCard
   put the long id of card "Script Editor" of stack pStack into tCard
   repeat for each item tMenu in "Background Color,Debug Background Color"
      set the cColor of button tMenu of tCard to empty
      -- (no colour is the window's own: grey, or dark in a dark IDE)
      check tMenu & ": no colour set yet shows Default", the label of button tMenu of tCard, "Default"
      set the cColor of button tMenu of tCard to "255,255,255"
      check tMenu & ": white shows White", the label of button tMenu of tCard, "White"
      set the cColor of button tMenu of tCard to "255,247,215"
      check tMenu & ": custard shows Custard Yellow", the label of button tMenu of tCard, "Custard Yellow"
      set the cColor of button tMenu of tCard to "10,20,30"
      check tMenu & ": another colour shows Other..", the label of button tMenu of tCard, "Other.."
      check tMenu & ": and keeps the colour", the cColor of button tMenu of tCard, "10,20,30"
   end repeat
end checkTheColourMenus

command checkTheUpdatesPane pStack
   local tCard
   put the long id of card "Updates" of stack pStack into tCard
   send "preOpenCard" to tCard
   repeat for each item tKind in "stable,maintainence,beta,development"
      check "Updates: Notify me of" && tKind && "releases is hidden", the visible of button ("Notify me of" && tKind && "releases") of tCard, false
   end repeat
   check "Updates: Check For Updates is at the top", the topLeft of button "Check For Updates" of tCard, "161,8"
   check "Updates: and shows", the visible of button "Check For Updates" of tCard, true
end checkTheUpdatesPane

-- Check For Updates in Preferences runs OXTB7's updater, the stack
-- oxtUpdater, as Help > Check for Updates does
command checkCheckForUpdates
   lock messages
   get the name of stack ($OXTB7_TOOLSET & "/libraries/revidelibrary.livecodescript")
   start using stack "revidelibrary"
   create stack "oxtUpdater"
   set the script of stack "oxtUpdater" to "on oxtRunUpdateCheck" & return & \
         "   dispatch " & quote & "updateChecked" & quote & " to stack " & quote & "oxtb7PreferencesTest" & quote & return & \
         "end oxtRunUpdateCheck"
   unlock messages
   put 0 into sUpdateChecks
   revIDECheckForUpdates
   check "Check For Updates runs OXTB7's updater", sUpdateChecks, 1
end checkCheckForUpdates

on updateChecked
   add 1 to sUpdateChecks
end updateChecked

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check
