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
--  * anything else picked is ignored;
--  * at a size, the stacks being made keep their own size: each gets the
--    inverse of the size as its _oxtbDisplayScale (an engine property,
--    under the scaleFactor), and OXTB7's own stacks 1; the scaleFactor, the
--    rect and what the stack saves are as they were; at 100% all are 1.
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
   checkStacksKeepTheirSize tLib, 150
   checkWindowsFitTheScreen tLib, true
   dispatch "oxtbPrefsSizePicked" to tLib with "Large", tMenu
   check "anything else picked is ignored", the cOxtbInterfaceSize of stack "revPreferences", 150
   dispatch "oxtbPrefsAppearance" to tLib with tCard
   check "opened again, the menu shows the size chosen", the label of tMenu, "150%"
   dispatch "oxtbPrefsSizePicked" to tLib with "100%", tMenu
   dispatch "oxtbInterfaceSizeApply" to tLib
   check "back at 100% the pixelScale is the screen's own", abs(the pixelScale - tBase) < 0.0001, true
   dispatch "oxtbInterfaceStackScale" to tLib with the long id of stack "Size Design Test"
   check "back at 100% a stack being made is at 1", the _oxtbDisplayScale of stack "Size Design Test", 1
   checkWindowsFitTheScreen tLib, false
end checkInterfaceSize

-- An OXTB7 window that opens partly off the screen, at a size other than
-- 100% (pMoves true): moved and made smaller onto it, below the toolbar's
-- top line, and moved no more once seen, unless its size changes; a
-- stack being made is left where it is. At 100% (pMoves false) nothing
-- is moved.
command checkWindowsFitTheScreen pLib, pMoves
   local tScreen, tIde, tUser, tRect, tUserRect, tWhen
   -- (a screen of its own: with -ui there is none)
   put "0,0,983,615" into tScreen
   if pMoves then put "at 150%" into tWhen else put "at 100%" into tWhen
   create stack "revFitTest"
   put the long id of stack "revFitTest" into tIde
   set the resizable of tIde to true
   set the minWidth of tIde to 50
   set the minHeight of tIde to 50
   create stack "Fit Design Test"
   put the long id of stack "Fit Design Test" into tUser
   put item 3 of tScreen - 100, item 4 of tScreen - 100, item 3 of tScreen + 900, item 4 of tScreen + 700 into tRect
   set the rect of tIde to tRect
   set the rect of tUser to tRect
   put the rect of tUser into tUserRect
   go tIde
   go tUser
   dispatch "oxtbInterfaceFitWatch" to pLib with tScreen
   if pMoves then
      check tWhen && "an OXTB7 window off the screen is moved onto it", \
            the right of tIde <= item 3 of tScreen and the bottom of tIde <= item 4 of tScreen and \
            the left of tIde >= item 1 of tScreen and the top of tIde >= item 2 of tScreen, true
      check tWhen && "and made no larger than the screen", the width of tIde <= item 3 of tScreen - item 1 of tScreen, true
      -- moved by the user: left there
      set the topLeft of tIde to item 1 of tScreen + 40, item 4 of tScreen - 20
      put the rect of tIde into tRect
      dispatch "oxtbInterfaceFitWatch" to pLib with tScreen
      check tWhen && "a window the user moved stays where it was put", the rect of tIde, tRect
      -- its size changed (as the Inspector's does): placed again
      set the height of tIde to 100
      dispatch "oxtbInterfaceFitWatch" to pLib with tScreen
      check tWhen && "a window whose size changed is moved onto the screen again", the bottom of tIde <= item 4 of tScreen, true
   else
      check tWhen && "an OXTB7 window off the screen is left as it is", the rect of tIde, tRect
   end if
   check tWhen && "a stack being made is never moved", the rect of tUser, tUserRect
   delete stack "revFitTest"
   delete stack "Fit Design Test"
end checkWindowsFitTheScreen

-- at pSize: a stack being made at its own size, OXTB7's at the size
command checkStacksKeepTheirSize pLib, pSize
   local tDesign, tIde, tFile
   check "this engine keeps a stack at its own size", value("oxtbInterfaceKeepsStacks()", pLib), true
   create stack "Size Design Test"
   set the rect of stack "Size Design Test" to 100, 100, 500, 400
   put the long id of stack "Size Design Test" into tDesign
   create stack "revSizeIde"
   put the long id of stack "revSizeIde" into tIde
   check "a stack being made is not OXTB7's", isIdeStack(pLib, tDesign), false
   check "a rev... stack is OXTB7's", isIdeStack(pLib, tIde), true
   check "the toolbar library is OXTB7's", isIdeStack(pLib, pLib), true
   dispatch "oxtbInterfaceStackScale" to pLib with tDesign
   dispatch "oxtbInterfaceStackScale" to pLib with tIde
   check "at" && pSize & "% a stack being made is drawn at the inverse", \
         abs(the _oxtbDisplayScale of tDesign - 100 / pSize) < 0.0001, true
   check "at" && pSize & "% OXTB7's stacks are drawn at the size", the _oxtbDisplayScale of tIde, 1
   check "its scaleFactor is its own", the scaleFactor of tDesign, 1
   check "its rect is its own", the rect of tDesign, "100,100,500,400"
   -- a card of it, as the front script's preOpenStack passes the target
   set the _oxtbDisplayScale of tDesign to 1
   dispatch "oxtbInterfaceStackScale" to pLib with the long id of card 1 of tDesign
   check "a card's stack is found from the card", abs(the _oxtbDisplayScale of tDesign - 100 / pSize) < 0.0001, true
   -- the display scale is never saved
   put specialFolderPath("temporary") & "/oxtb7-size-design.livecode" into tFile
   set the filename of tDesign to tFile
   save tDesign
   delete stack "Size Design Test"
   put the long id of stack tFile into tDesign
   check "a saved stack opens at 1", the _oxtbDisplayScale of tDesign, 1
   check "it saved no custom property for it", "_oxtbDisplayScale" is among the lines of the customKeys of tDesign, false
   delete stack "revSizeIde"
   delete file tFile
end checkStacksKeepTheirSize

-- the library's oxtbInterfaceIdeStack(pStack), pStack a long id (its
-- quotes written as quote in the expression value evaluates)
function isIdeStack pLib, pStack
   replace quote with quote & " & quote & " & quote in pStack
   return value("oxtbInterfaceIdeStack(" & quote & pStack & quote & ")", pLib)
end isIdeStack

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
