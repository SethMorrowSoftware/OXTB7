script "oxtb7DarkIconsTest"
-- The Inspector's dark icons in a dark IDE. The grid of the Contents and
-- Custom Properties panes' table buttons, the Text Formatting pane's
-- Center and the arrows of the Geometry pane's object menus (revIcons'
-- images 202672, 200451 and 200888) were drawn black, or dark blue, for a
-- light IDE, and could not be seen on a dark one. As each inspector opens
-- while the IDE is dark, the front script (oxtbInspectorDarkIcons in
-- revfrontscriptlibrary) gives it a light copy of each, with the same id,
-- which its buttons find before revIcons' own; while it is light, the
-- copies go. A button's icon property is the same either way, revIcons
-- is not changed, and a user's stack is not touched. The screenshot tour
-- (tools/ci/ui-tour.livecodescript, its ICON check) pictures the panes,
-- light and dark.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/dark-icons.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

constant kIcons = "202672,200451,200888"
constant kPalette = "revPropertyPalette 99"

local sOut

on startup
   try
      lock messages
      get the name of stack ($OXTB7_TOOLSET & "/libraries/revfrontscriptlibrary.livecodescript")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revicons.rev")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revpalette.rev")
      unlock messages
      checkLightIcon
      checkTheInspector
      checkOtherStacks
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check

command darkIcons pTarget, pDark
   dispatch "oxtbInspectorDarkIcons" to stack "revfrontscriptlibrary" with pTarget, pDark
end darkIcons

function copyOf pStack, pIcon
   dispatch function "oxtbDarkIconCopy" to stack "revfrontscriptlibrary" with pStack, pIcon
   return the result
end copyOf

function lightIcon pData
   dispatch function "oxtbLightIcon" to stack "revfrontscriptlibrary" with pData
   return the result
end lightIcon

-- a pixel of imageData: its pad byte, then red, green and blue
function pixel pPad, pRed, pGreen, pBlue
   return numToByte(pPad) & numToByte(pRed) & numToByte(pGreen) & numToByte(pBlue)
end pixel

function pixelText pData
   return byteToNum(byte 1 of pData) & comma & byteToNum(byte 2 of pData) & comma \
         & byteToNum(byte 3 of pData) & comma & byteToNum(byte 4 of pData)
end pixelText

-- oxtbLightIcon: a pixel darker than middle grey as light as it was
-- dark, its hue kept; lighter ones as they were
command checkLightIcon
   check "black is near white", pixelText(lightIcon(pixel(0, 17, 17, 17))), "0,238,238,238"
   check "dark blue is a light blue", pixelText(lightIcon(pixel(0, 68, 71, 126))), "0,129,132,187"
   check "white is as it was", pixelText(lightIcon(pixel(0, 255, 255, 255))), "0,255,255,255"
   check "middle grey is as it was", pixelText(lightIcon(pixel(0, 128, 128, 128))), "0,128,128,128"
   check "the pad byte is kept", pixelText(lightIcon(pixel(7, 0, 0, 0))), "7,255,255,255"
   check "each pixel, in order", pixelText(byte 5 to 8 of lightIcon(pixel(0, 255, 255, 255) & pixel(0, 0, 0, 0))), "0,255,255,255"
end checkLightIcon

command checkTheInspector
   local tPalette, tOriginals, tKeys, tCopy, tOriginal, tButton, tLight, tDark, tDefault
   lock messages
   clone stack "revTemplatePalette" as kPalette
   unlock messages
   put the long id of stack kPalette into tPalette
   repeat for each item tIcon in kIcons
      put the imageData of image id tIcon of stack "revIcons" into tOriginals[tIcon]
   end repeat
   put the customKeys of stack kPalette into tKeys
   put the long id of button "New key" of card "revContents" of stack kPalette into tButton
   check "the Contents pane's table button shows revIcons' grid", the icon of tButton, 202672
   put buttonLightness(tButton) into tLight

   -- light, with no copies: nothing is made or set
   darkIcons tPalette, false
   repeat for each item tIcon in kIcons
      check "light: no copy of" && tIcon, copyOf(kPalette, tIcon), empty
   end repeat
   check "light: no custom property is set", the customKeys of stack kPalette, tKeys

   -- dark: a light copy of each, with its id, its size and its clear pixels
   set the lockMessages to false
   put "revIcons" into tDefault
   set the defaultStack to tDefault
   darkIcons tPalette, true
   check "the messages are as they were locked", the lockMessages, false
   check "the defaultStack is as it was", the short name of the defaultStack, tDefault
   repeat for each item tIcon in kIcons
      put copyOf(kPalette, tIcon) into tCopy
      put the long id of image id tIcon of stack "revIcons" into tOriginal
      check "dark: a copy of" && tIcon, tCopy is not empty, true
      if tCopy is empty then next repeat
      check "dark: it has the icon's id", the id of tCopy, tIcon
      check "dark: it is not shown", the visible of tCopy, false
      check "dark:" && tIcon && "is as wide and tall", the width of tCopy & comma & the height of tCopy, \
            the width of tOriginal & comma & the height of tOriginal
      check "dark:" && tIcon && "has its clear pixels", the alphaData of tCopy, the alphaData of tOriginal
      -- (the engine keeps no colour for a clear pixel: only those it shows)
      check "dark:" && tIcon && "is its light picture", shown(the imageData of tCopy, the alphaData of tCopy), \
            shown(lightIcon(the imageData of tOriginal), the alphaData of tOriginal)
      check "dark:" && tIcon && "shows some pixels", the number of bytes of shown(the imageData of tCopy, the alphaData of tCopy) > 0, true
   end repeat
   check "dark: the copies are in one group", the number of controls of the owner of copyOf(kPalette, 202672), 3
   check "dark: a button's icon is still the same", the icon of tButton, 202672
   put buttonLightness(tButton) into tDark
   check "dark: the button draws the light grid (" & tLight && "then" && tDark & ")", tDark > tLight + 60, true
   -- as the Text Formatting pane's script sets its icons again
   put the long id of button "center" of group "textAlign group" of card "revTextFormatting" of stack kPalette into tButton
   put buttonLightness(tButton) into tLight
   set the icon of tButton to 200450
   set the icon of tButton to 200451
   check "dark: a button set the icon again still draws the copy", buttonLightness(tButton), tLight
   check "dark: once made, the copies are made no more", copiesAfterAgain(tPalette), 3
   repeat for each item tIcon in kIcons
      check "revIcons'" && tIcon && "is not changed", the imageData of image id tIcon of stack "revIcons", tOriginals[tIcon]
   end repeat

   -- light again: the copies go
   put the long id of button "New key" of card "revContents" of stack kPalette into tButton
   darkIcons tPalette, false
   repeat for each item tIcon in kIcons
      check "light again: no copy of" && tIcon, copyOf(kPalette, tIcon), empty
   end repeat
   check "light again: the button draws revIcons' grid", buttonLightness(tButton) < tDark - 60, true
   check "light again: its icon is the same", the icon of tButton, 202672
   lock messages
   close stack kPalette
   unlock messages
end checkTheInspector

-- pData's pixels that pAlpha shows (not clear), as text: "r,g,b" a line
function shown pData, pAlpha
   local tOut
   repeat with i = 1 to the number of bytes of pAlpha
      if byteToNum(byte i of pAlpha) > 0 then
         put byteToNum(byte (i - 1) * 4 + 2 of pData) & comma & byteToNum(byte (i - 1) * 4 + 3 of pData) \
               & comma & byteToNum(byte (i - 1) * 4 + 4 of pData) & return after tOut
      end if
   end repeat
   return tOut
end shown

function copiesAfterAgain pPalette
   darkIcons pPalette, true
   return the number of controls of the owner of copyOf(kPalette, 202672)
end copiesAfterAgain

-- how light pButton is drawn: the sum of the lightness of the pixels of a
-- picture of it
function buttonLightness pButton
   local tData, tSum
   lock messages
   export snapshot from pButton to tData as PNG
   if there is not a stack "oxtbDarkIconsPictures" then
      create invisible stack "oxtbDarkIconsPictures"
      set the defaultStack to "oxtbDarkIconsPictures"
      create image "Picture"
   end if
   set the text of image "Picture" of stack "oxtbDarkIconsPictures" to tData
   put the imageData of image "Picture" of stack "oxtbDarkIconsPictures" into tData
   unlock messages
   put 0 into tSum
   repeat with i = 1 to the number of bytes of tData - 3 step 4
      add byteToNum(byte i + 1 of tData) + byteToNum(byte i + 2 of tData) + byteToNum(byte i + 3 of tData) to tSum
   end repeat
   return round(tSum / 3)
end buttonLightness

-- a stack of a user's, with a button of the grid, and IDE stacks other
-- than the Inspector's
command checkOtherStacks
   local tKeys
   lock messages
   create stack "My Icons"
   set the defaultStack to "My Icons"
   create button "Grid"
   set the icon of it to 202672
   unlock messages
   put the customKeys of stack "My Icons" into tKeys
   darkIcons the long id of stack "My Icons", true
   check "a user's stack gets no copy", copyOf("My Icons", 202672), empty
   check "nor a custom property", the customKeys of stack "My Icons", tKeys
   check "its button's icon is the same", the icon of button "Grid" of stack "My Icons", 202672
   darkIcons the long id of stack "revIcons", true
   check "revIcons gets none", copyOf("revIcons", 202672), empty
end checkOtherStacks
