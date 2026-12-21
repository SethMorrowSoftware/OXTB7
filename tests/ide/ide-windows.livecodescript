script "oxtb7IdeWindowsTest"
-- What the pictures of the IDE's windows (tools/ci/ui_tour.py) found
-- wrong, and the fixes, run with the engine:
--
-- * The toolbar's menu bar sized its menus' titles with sortButtonWidths,
--   on opening, on Linux and Windows. It read the names of a group
--   "Menubar" of the defaultStack, which no stack has, and stopped with an
--   error the handler that had opened the toolbar's card: the Dictionary's
--   close, the Property Inspector's open. It now sizes the toolbar's own
--   menus, each as wide as its title, one after another.
-- * The Project Browser, on a user's first start (no saved rect), set its
--   rect to empty and stopped before it registered for the IDE's
--   messages: it opened empty and stayed so. And it opened in the light
--   colours it was saved in whatever the IDE's were (only a change of them
--   while it was open recoloured it): it now colours itself as it opens.
-- * The Script Editor's menus (File, Edit, Debug, Handler, Window, Help)
--   kept the widths they were laid out with for the Mac's font: on Linux
--   and Windows each title was cut off by the next menu. Its group's
--   sizeMenubarButtons, which nothing sent, now makes each as wide as its
--   title, one after another, when the group is resized.
-- * View > "LiveCode UI Elements in Lists" is "OXTB7 UI Elements in
--   Lists", and the menu bar still answers the old name.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/ide-windows.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut, sRegistered, sReset, sToggled

on startup
   try
      checkTheMenuWidths
      checkTheEditorMenus
      checkTheViewMenu
      checkTheProjectBrowser
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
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

-- The menu bar's sortButtonWidths, sent with another stack the
-- defaultStack, as it is when the toolbar's card opens
command checkTheMenuWidths
   local tGroup, tError, tLeft, tRight, tOk, tWidths
   lock messages
   get the name of stack ($OXTB7_TOOLSET & "/palettes/revmenubar.rev")
   create stack "oxtb7 Other Stack"
   unlock messages
   put the long id of group "revMenuBar" of card 1 of stack "revMenubar" into tGroup
   check "the menu bar's group has its menus", the number of buttons of tGroup >= 9
   put the left of button "File" of tGroup into tLeft
   -- one too narrow and one too wide, to be put right
   set the width of button "Edit" of tGroup to 3
   set the width of button "Help" of tGroup to 300
   set the defaultStack to "oxtb7 Other Stack"
   try
      dispatch "sortButtonWidths" to tGroup
   catch tError
   end try
   check "sortButtonWidths runs without an error with another stack the defaultStack", tError is empty
   if tError is not empty then put "  " & line 1 of tError & return after sOut
   if not (the platform contains "linux" or the platform contains "win") then
      check "on" && the platform && "it leaves the menus as they are", the width of button "Edit" of tGroup is 3
      exit checkTheMenuWidths
   end if
   check "the first menu stays where it was", the left of button "File" of tGroup is tLeft
   -- (with -ui the engine has no fonts: each title measures 0 and a
   -- control is at least 1 wide; the tour measures them in the IDE)
   put true into tOk
   put tLeft into tRight
   repeat with i = 1 to the number of buttons of tGroup
      if the width of button i of tGroup is not max(1, the formattedWidth of button i of tGroup) then put false into tOk
      if the left of button i of tGroup is not tRight then put false into tOk
      put the right of button i of tGroup into tRight
      put the short name of button i of tGroup & ":" & the width of button i of tGroup & " " after tWidths
   end repeat
   check "each menu is as wide as its title, one after another", tOk
   if tOk is not true then put "  " & tWidths & return after sOut
   check "Help is no wider than its title", the width of button "Help" of tGroup < 100
   if the formattedWidth of button "Edit" of tGroup > 0 then
      check "Edit is wide enough for its title", the width of button "Edit" of tGroup > 20
   end if
end checkTheMenuWidths

-- The Script Editor's menus, in the window it is made from
command checkTheEditorMenus
   local tGroup, tError, tLeft, tRight, tOk, tWidths
   lock messages
   get the name of stack ($OXTB7_TOOLSET & "/palettes/revscripteditor.rev")
   unlock messages
   put the long id of group "Menubar" of card "Main" of stack "revSETemplate" into tGroup
   check "the Script Editor's menu bar has its six menus", the number of buttons of tGroup is 6
   put the left of button 1 of tGroup into tLeft
   set the width of button 2 of tGroup to 3
   set the width of button 6 of tGroup to 300
   try
      dispatch "sizeMenubarButtons" to tGroup
   catch tError
   end try
   check "sizeMenubarButtons runs without an error", tError is empty
   if tError is not empty then put "  " & line 1 of tError & return after sOut
   if not (the platform contains "linux" or the platform contains "win") then
      check "on" && the platform && "it leaves the menus as they are", the width of button 2 of tGroup is 3
      exit checkTheEditorMenus
   end if
   check "the first menu stays where it was", the left of button 1 of tGroup is tLeft
   put true into tOk
   put tLeft into tRight
   repeat with i = 1 to the number of buttons of tGroup
      if the width of button i of tGroup is not max(1, the formattedWidth of button i of tGroup) then put false into tOk
      if the left of button i of tGroup is not tRight then put false into tOk
      put the right of button i of tGroup into tRight
      put the short name of button i of tGroup & ":" & the width of button i of tGroup & " " after tWidths
   end repeat
   check "each menu is as wide as its title, one after another", tOk
   if tOk is not true then put "  " & tWidths & return after sOut
   check "the last is no wider than its title", the width of button 6 of tGroup < 100
end checkTheEditorMenus

-- View: the item's name, and the menu bar's answer to it and to the old
-- name (a script that sends menuPick to the View menu may still use it)
command checkTheViewMenu
   local tMenu, tError, tGroup
   put the long id of group "revMenuBar" of card 1 of stack "revMenubar" into tGroup
   put the text of button "View" of tGroup into tMenu
   check "the View menu says OXTB7 UI Elements in Lists", "OXTB7 UI Elements in Lists" is in tMenu
   check "and not LiveCode UI Elements", "LiveCode" is not in tMenu
   check "the menu bar builds it under its new name", \
         "toggleMenuItem(" & quote & "OXTB7 UI Elements in Lists" & quote is in the script of tGroup \
         or "toggleMenuItem(" & quote & "OXTB7 UI Elements in Lists" & quote is in the script of stack "revMenubar"
   -- the Preferences' button the case sets
   lock messages
   create stack "revPreferencesGUI"
   set the name of card 1 of stack "revPreferencesGUI" to "general"
   set the defaultStack to "revPreferencesGUI"
   create button "show revolution stacks"
   unlock messages
   insert the script of me into front
   repeat for each item tName in "OXTB7 UI Elements in Lists,LiveCode UI Elements In Lists"
      put empty into sToggled
      put empty into tError
      try
         send "menuPick" && quote & tName & quote to button "View" of tGroup
      catch tError
      end try
      check "View >" && tName && "shows or hides the IDE's stacks in lists", sToggled is true and tError is empty
      if tError is not empty then put "  " & line 1 of tError & return after sOut
   end repeat
   remove the script of me from front
end checkTheViewMenu

-- what the case ends with; a front script sees it
on ideShowUIElements
   put true into sToggled
end ideShowUIElements

on revToggleShowStacks
end revToggleShowStacks

-- The Project Browser's preOpenStack, with no saved rect and with one
command checkTheProjectBrowser
   local tError, tRect
   lock messages
   get the name of stack ($OXTB7_TOOLSET & "/palettes/revProjectBrowser.livecode")
   create stack "revPreferences"
   unlock messages
   insert the script of me into front
   put false into sRegistered
   try
      send "preOpenStack" to stack "revProjectBrowser"
   catch tError
   end try
   check "with no saved rect it opens without an error", tError is empty
   if tError is not empty then put "  " & line 1 of tError & return after sOut
   check "and registers for the IDE's messages", sRegistered
   check "and starts with an empty browser", sReset is true
   put 120,140,520,640 into tRect
   set the cProjectBrowserRect of stack "revPreferences" to tRect
   put false into sRegistered
   put empty into tError
   try
      send "preOpenStack" to stack "revProjectBrowser"
   catch tError
   end try
   check "with a saved rect it opens without an error", tError is empty
   -- (with -ui there is no screen, so it then moves to the screen's
   -- middle, as it does when the saved place is off every screen)
   check "the size it was saved at", the width of stack "revProjectBrowser" is 400 \
         and the height of stack "revProjectBrowser" is 500
   check "and registers for the IDE's messages too", sRegistered
   -- in the IDE's colours, as ideColorGet (revCore's, here this script's)
   -- gives them
   check "it takes the IDE's background", the backgroundColor of stack "revProjectBrowser" is "11,12,13"
   check "its rows' names the IDE's text colour", \
         the textColor of field "name" of group "line1" of group "object list" of card "treeView" of stack "revProjectBrowser" is "201,202,203" \
         and the textColor of field "name" of group "line50" of group "object list" of card "treeView" of stack "revProjectBrowser" is "201,202,203"
   check "its rows' kinds the IDE's muted text colour", \
         the textColor of field "type" of group "line1" of group "object list" of card "treeView" of stack "revProjectBrowser" is "101,102,103"
   remove the script of me from front
end checkTheProjectBrowser

-- revCore's, which a test has not: a colour for each of the IDE's names
function ideColorGet pTag
   switch pTag
      case "pb_palette_background"
         return "11,12,13"
      case "text"
         return "201,202,203"
      case "text_muted"
         return "101,102,103"
   end switch
   return "1,1,1"
end ideColorGet

-- the Project Browser's own handlers that need the whole IDE: a front
-- script answers them in its place
on registerForMessages
   if the short name of the target is "revProjectBrowser" then
      put true into sRegistered
      exit registerForMessages
   end if
   pass registerForMessages
end registerForMessages

on resetBrowser
   put true into sReset
end resetBrowser

on ideRefresh
end ideRefresh
