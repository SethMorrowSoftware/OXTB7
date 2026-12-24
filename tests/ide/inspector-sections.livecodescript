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
   checkTheLinkLabel
   checkTheEffectsList
   checkTheBlendingPreview
end checkInspector

-- a stack's Colors & Patterns pane: the label "Underline" has room for its
-- word (it read "Inderline" on Linux), and ends where it did
command checkTheLinkLabel
   local tField, tNeeds
   repeat for each item tStack in "revTemplatePalette,revPropertyPalette 1"
      put the long id of field "underlineLinks" of card "revColorsStack" of stack tStack into tField
      check tStack & ": the Underline label is where it was saved", the rect of tField, "42,479,105,499"
      dispatch "oxtbInspectorLinkLabel" to stack "revfrontscriptlibrary" with the long id of card 1 of stack tStack
      check tStack & ": the Underline label is wider to its left", the rect of tField, "12,479,105,499"
      lock messages
      go invisible card "revColorsStack" of stack tStack
      put the formattedWidth of tField into tNeeds
      close stack tStack
      unlock messages
      check tStack & ": and holds its word (" & tNeeds & " of" && the width of tField & ")", tNeeds <= the width of tField, true
      -- a second opening moves nothing more
      dispatch "oxtbInspectorLinkLabel" to stack "revfrontscriptlibrary" with the long id of card 1 of stack tStack
      check tStack & ": opening again moves nothing", the rect of tField, "12,479,105,499"
   end repeat
   -- a field that is somewhere else is left there
   set the rect of field "underlineLinks" of card "revColorsStack" of stack "revPropertyPalette 1" to "40,479,105,499"
   dispatch "oxtbInspectorLinkLabel" to stack "revfrontscriptlibrary" with the long id of card 1 of stack "revPropertyPalette 1"
   check "a label that was moved is left where it is", the rect of field "underlineLinks" of card "revColorsStack" of stack "revPropertyPalette 1", "40,479,105,499"
   -- and a user's stack with the same names is not touched
   lock messages
   create stack "My Colours Look-alike"
   set the defaultStack to "My Colours Look-alike"
   set the name of this card to "revColorsStack"
   create field "underlineLinks"
   set the rect of field "underlineLinks" to "42,479,105,499"
   unlock messages
   dispatch "oxtbInspectorLinkLabel" to stack "revfrontscriptlibrary" with the long id of card 1 of stack "My Colours Look-alike"
   check "a user's stack is not changed", the rect of field "underlineLinks" of stack "My Colours Look-alike", "42,479,105,499"
end checkTheLinkLabel

-- the Blending pane previews its inks on the picture of its own image
-- "OXTB7 Logo Large 64px.png" (it put back Revolution's logo from a
-- custom property each time it opened)
command checkTheBlendingPreview
   local tCard
   lock messages
   get the name of stack ($OXTB7_TOOLSET & "/libraries/revbackscriptlibrary.livecodescript")
   insert script of stack "revbackscriptlibrary" into back
   create stack "Blend Target"
   set the defaultStack to "Blend Target"
   create button "B"
   set the blendLevel of button "B" of stack "Blend Target" to 30
   set the cREVLinked of stack "revPropertyPalette 1" to the long id of button "B" of stack "Blend Target"
   set the defaultStack to "revPropertyPalette 1"
   go to card "revBlending" of stack "revPropertyPalette 1"
   put the long id of card "revBlending" of stack "revPropertyPalette 1" into tCard
   check "the Blending pane's logo image is OXTB7's", there is an image "OXTB7 Logo Large 64px.png" of tCard, true
   check "no image is Revolution's", there is an image "Revolution Logo Large.png" of tCard, false
   put empty into image "Preview 2" of tCard
   unlock messages
   dispatch "revUpdatePalette" to tCard
   lock messages
   check "the preview is the logo image's picture", the text of image "Preview 2" of tCard is the text of image "OXTB7 Logo Large 64px.png" of tCard, true
   check "the preview is 64 pixels square", the formattedWidth of image "Preview 2" of tCard & "x" & the formattedHeight of image "Preview 2" of tCard, "64x64"
   check "the preview takes the object's blend level", the blendLevel of image "Preview 2" of tCard, 30
   -- (its revSelectInk, sent in 20 milliseconds, needs the open pane)
   repeat for each line tMessage in the pendingMessages
      cancel item 1 of tMessage
   end repeat
end checkTheBlendingPreview

-- the Graphic Effects pane's list: in a dark IDE a darker panel and the
-- desktop's selection colour under the selected effect; in a light one
-- the colours it was saved with
command checkTheEffectsList
   local tGroup
   put the long id of group "Effect Select" of card "revGraphicEffects" of stack "revPropertyPalette 1" into tGroup
   check "the effects panel is saved at blendLevel 60", the blendLevel of graphic "background" of tGroup, 60
   check "the selected effect's bar is saved light blue", the backColor of graphic "selection" of tGroup, "181,213,255"
   set the hiliteColor to "53,90,140"
   dispatch "oxtbInspectorEffectsColors" to stack "revfrontscriptlibrary" with the long id of card 1 of stack "revPropertyPalette 1", true
   check "dark: the effects panel is darker", the blendLevel of graphic "background" of tGroup, 88
   check "dark: the selected effect's bar is the desktop's selection colour", the backColor of graphic "selection" of tGroup, "53,90,140"
   -- a light selection colour (macOS's in dark mode) would not show the
   -- IDE's white words: a darker blue is under them
   set the hiliteColor to "179,215,255"
   dispatch "oxtbInspectorEffectsColors" to stack "revfrontscriptlibrary" with the long id of card 1 of stack "revPropertyPalette 1", true
   check "dark: a light selection colour is not put under the white words", the backColor of graphic "selection" of tGroup, "52,97,153"
   set the hiliteColor to "53,90,140"
   dispatch "oxtbInspectorEffectsColors" to stack "revfrontscriptlibrary" with the long id of card 1 of stack "revPropertyPalette 1", false
   check "light: the effects panel is as saved", the blendLevel of graphic "background" of tGroup, 60
   check "light: the selected effect's bar is as saved", the backColor of graphic "selection" of tGroup, "181,213,255"
   -- any other stack is left as it is
   lock messages
   create stack "My Effects Look-alike"
   set the defaultStack to "My Effects Look-alike"
   set the name of card 1 of stack "My Effects Look-alike" to "revGraphicEffects"
   create group "Effect Select"
   create graphic "background" in group "Effect Select"
   set the blendLevel of graphic "background" of group "Effect Select" to 60
   unlock messages
   dispatch "oxtbInspectorEffectsColors" to stack "revfrontscriptlibrary" with the long id of card 1 of stack "My Effects Look-alike", true
   check "a user's effects list is not changed", the blendLevel of graphic "background" of group "Effect Select" of card 1 of stack "My Effects Look-alike", 60
end checkTheEffectsList

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check
