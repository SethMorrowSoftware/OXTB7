script "oxtb7InspectorSectionsTest"
-- The Inspector's Section menu, as in LiveCode 7.1.4. OXT Lite 7 hid it and
-- put a row of nine icons in its place, one for each of a stack's
-- sections, so Graphic Effects, Icons & Border, Geometry and the other
-- panes only a control has could not be reached (reported from a
-- Raspberry Pi: "where's the Effects tab?"). The front script shows the
-- menu again and hides the icons as each inspector opens
-- (oxtbInspectorSections in revfrontscriptlibrary).
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/inspector-sections.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut

on startup
   try
      checkInspector
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

command checkInspector
   local tStack
   lock messages
   get the name of stack ($OXTB7_TOOLSET & "/palettes/revpalette.rev")
   get the name of stack ($OXTB7_TOOLSET & "/libraries/revcommonlibrary.livecodescript")
   get the name of stack ($OXTB7_TOOLSET & "/libraries/revfrontscriptlibrary.livecodescript")
   unlock messages
   check "the inspector is revTemplatePalette", the short name of stack ($OXTB7_TOOLSET & "/palettes/revpalette.rev"), "revTemplatePalette"
   -- an inspector the IDE opens is a copy named revPropertyPalette <n>
   lock messages
   clone stack "revTemplatePalette"
   set the name of it to "revPropertyPalette 1"
   unlock messages
   start using stack "revcommonlibrary"
   repeat for each item tStack in "revTemplatePalette,revPropertyPalette 1"
      dispatch "oxtbInspectorSections" to stack "revfrontscriptlibrary" with the long id of card 1 of stack tStack
      check tStack & ": the Section menu shows", the visible of button "Section" of background "revBackdrop" of stack tStack, true
      check tStack & ": the stack-only icons do not", the visible of group "sectionTabs" of background "revBackdrop" of stack tStack, false
   end repeat
   -- any other stack is left as it is
   lock messages
   create stack "My Inspector Look-alike"
   set the defaultStack to "My Inspector Look-alike"
   create group "revBackdrop"
   create button "Section" in group "revBackdrop"
   set the backgroundBehavior of group "revBackdrop" to true
   hide button "Section" of group "revBackdrop"
   unlock messages
   dispatch "oxtbInspectorSections" to stack "revfrontscriptlibrary" with the long id of card 1 of stack "My Inspector Look-alike"
   check "a user's stack is not changed", the visible of button "Section" of background "revBackdrop" of stack "My Inspector Look-alike", false
end checkInspector

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check
