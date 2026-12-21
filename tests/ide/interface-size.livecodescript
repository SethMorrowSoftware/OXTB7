script "oxtb7InterfaceSizeTest"
-- Preferences > Appearance > Interface size (libraries/oxtbtoolbar), on
-- Linux: OXTB7 drawn at 100% (the default), 125%, 150%, 175% or 200%,
-- by setting the pixelScale to the screen's own times the size.
--  * with no size chosen it is 100%, and applying it sets nothing: the
--    engine is left exactly as it started;
--  * the Appearance pane shows the menu under the Toolbar look's, with
--    the five sizes and the size chosen, inside the pane, and the Toolbar
--    look's note under both;
--  * a size picked from it is kept as the preference and sets the
--    pixelScale to the screen's own times it; 100% sets it back;
--  * anything else picked is ignored.
-- On Windows and macOS, whose engines cannot set the pixelScale, there is
-- no menu. (The tour's interface-size step chooses 125% in the whole IDE
-- and checks every window on the screen.)
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/interface-size.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut

on startup
   try
      checkInterfaceSize
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

command checkInterfaceSize
   local tPrefs, tLib, tBase, tCard, tGroup, tMenu, tLook, tNote, tSizable
   lock messages
   create stack "revPreferences"
   get the name of stack ($OXTB7_TOOLSET & "/libraries/oxtbtoolbar.livecodescript")
   put the long id of stack "oxtbToolbar" into tLib
   get the name of stack ($OXTB7_TOOLSET & "/palettes/revpreferencesgui.rev")
   put the short name of stack ($OXTB7_TOOLSET & "/palettes/revpreferencesgui.rev") into tPrefs
   unlock messages
   put value("oxtbInterfaceSizable()", tLib) into tSizable
   check "the size can be chosen on Linux only", tSizable, (the platform is "Linux" and the usePixelScaling)
   -- no size chosen
   put the pixelScale into tBase
   check "with no size chosen it is 100%", value("oxtbInterfaceSize()", tLib), 100
   set the cOxtbInterfaceSize of stack "revPreferences" to "300"
   check "a size that is not one of the five is 100%", value("oxtbInterfaceSize()", tLib), 100
   set the cOxtbInterfaceSize of stack "revPreferences" to empty
   dispatch "oxtbInterfaceSizeApply" to tLib
   check "at 100% the pixelScale is left as it was", the pixelScale, tBase
   -- the Appearance pane
   put the long id of card "Appearance" of stack tPrefs into tCard
   put the long id of group "Appearance" of tCard into tGroup
   dispatch "oxtbPrefsAppearance" to tLib with tCard
   check "the Toolbar look menu is made", there is a button "oxtbToolbarLook" of tGroup, true
   if not tSizable then
      check "there is no Interface size menu where the size cannot be chosen", there is a button "oxtbInterfaceSize" of tGroup, false
      exit checkInterfaceSize
   end if
   check "the Interface size menu is made", there is a button "oxtbInterfaceSize" of tGroup, true
   if there is not a button "oxtbInterfaceSize" of tGroup then exit checkInterfaceSize
   put the long id of button "oxtbInterfaceSize" of tGroup into tMenu
   put the long id of button "oxtbToolbarLook" of tGroup into tLook
   put the long id of field "oxtbToolbarLookNote" of tGroup into tNote
   check "its label says Interface size:", the text of field "oxtbInterfaceSizeLabel" of tGroup, "Interface size:"
   check "it offers the five sizes", the text of tMenu, "100%" & cr & "125%" & cr & "150%" & cr & "175%" & cr & "200%"
   check "it shows 100% when no size is chosen", the label of tMenu, "100%"
   check "it is under the Toolbar look menu", the top of tMenu > the bottom of tLook, true
   check "it is lined up with it", the left of tMenu & comma & the right of tMenu, the left of tLook & comma & the right of tLook
   check "it is inside the pane", the bottom of tMenu <= the bottom of tGroup, true
   check "the Toolbar look's note is under it", the top of tNote >= the bottom of tMenu, true
   check "the note says which choice waits for a restart", the text of tNote, "The toolbar look changes when OXTB7 next starts."
   -- opened again, it is not made twice
   dispatch "oxtbPrefsAppearance" to tLib with tCard
   check "opened again, there is one menu", menusNamed(tGroup, "oxtbInterfaceSize"), 1
   -- a choice
   dispatch "oxtbPrefsSizePicked" to tLib with "150%", tMenu
   check "150% is kept as the preference", the cOxtbInterfaceSize of stack "revPreferences", 150
   check "the menu shows 150%", the label of tMenu, "150%"
   dispatch "oxtbInterfaceSizeApply" to tLib
   check "at 150% the pixelScale is the screen's own times 1.5", abs(the pixelScale - tBase * 1.5) < 0.0001, true
   dispatch "oxtbPrefsSizePicked" to tLib with "Large", tMenu
   check "anything else picked is ignored", the cOxtbInterfaceSize of stack "revPreferences", 150
   dispatch "oxtbPrefsAppearance" to tLib with tCard
   check "opened again, the menu shows the size chosen", the label of tMenu, "150%"
   dispatch "oxtbPrefsSizePicked" to tLib with "100%", tMenu
   dispatch "oxtbInterfaceSizeApply" to tLib
   check "back at 100% the pixelScale is the screen's own", abs(the pixelScale - tBase) < 0.0001, true
end checkInterfaceSize

function menusNamed pGroup, pName
   local tCount
   put 0 into tCount
   repeat with i = 1 to the number of buttons of pGroup
      if the short name of button i of pGroup is pName then add 1 to tCount
   end repeat
   return tCount
end menusNamed

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check
