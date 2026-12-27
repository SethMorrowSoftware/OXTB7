script "oxtb7EditorDarkIconsTest"
-- The Script Editor's icons in a dark IDE. The arrows of its Undo, Redo,
-- Step Into, Step Over and Step Out are dark blue, with black lines beside
-- the three steps', for a light IDE (revIcons' images 205006, 205007,
-- 205002, 205001 and 205000): in a dark one they were hard to see, and the
-- lines not at all. While the IDE is dark each new Script Editor has a
-- light copy of each with the same id (oxtbEditorDarkIcons in
-- revfrontscriptlibrary.livecodescript, sent by revEditScriptInNewWindow),
-- which the engine finds before revIcons' own; while it is light, none.
-- The screenshot tour (tools/ci/ui-tour.livecodescript, its ICON check)
-- pictures the window as it opens, light and dark.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/editor-dark-icons.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

constant kIcons = "205006,205007,205002,205001,205000"
constant kEditor = "revNewScriptEditor 1"
-- the grey a dark macOS draws the window in, and how far from it an icon
-- has to be, as in the tour's ICON check
constant kDarkGrey = 56
constant kIconContrast = 45

local sOut

on startup
   try
      lock messages
      get the name of stack ($OXTB7_TOOLSET & "/libraries/revfrontscriptlibrary.livecodescript")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revicons.rev")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revscripteditor.rev")
      -- as revEditScriptInNewWindow makes a new one
      clone invisible stack "revSETemplate" as kEditor
      unlock messages
      checkTheEditor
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

command darkIcons pDark
   dispatch "oxtbEditorDarkIcons" to stack "revfrontscriptlibrary" with the long id of stack kEditor, pDark
end darkIcons

function copyOf pIcon
   dispatch function "oxtbDarkIconCopy" to stack "revfrontscriptlibrary" with kEditor, pIcon
   return the result
end copyOf

command checkTheEditor
   local tIcon, tIcons, tCopy, tOriginal, tOriginals, tDim, tFar, tDefault, b

   repeat with b = 1 to the number of buttons of group "Toolbar" of card 1 of stack kEditor
      put the icon of button b of group "Toolbar" of card 1 of stack kEditor & comma after tIcons
   end repeat
   repeat for each item tIcon in kIcons
      put the imageData of image id tIcon of stack "revIcons" into tOriginals[tIcon]
      if howFar(the long id of image id tIcon of stack "revIcons") < kIconContrast then put tIcon & comma after tDim
   end repeat
   check "revIcons' own can hardly be seen on a dark window", tDim, kIcons & comma

   -- light: nothing is made
   darkIcons false
   check "light: no copies", copies(), empty

   -- dark: a light copy of each, with its id, its size and its clear pixels
   put "revIcons" into tDefault
   set the defaultStack to tDefault
   darkIcons true
   check "the messages are as they were locked", the lockMessages, false
   check "the defaultStack is as it was", the short name of the defaultStack, tDefault
   check "dark: a copy of each", copies(), kIcons & comma
   repeat for each item tIcon in kIcons
      put copyOf(tIcon) into tCopy
      if tCopy is empty then next repeat
      put the long id of image id tIcon of stack "revIcons" into tOriginal
      check "dark:" && tIcon && "is not shown", the visible of tCopy, false
      check "dark:" && tIcon && "is as wide and tall", the width of tCopy & comma & the height of tCopy, \
            the width of tOriginal & comma & the height of tOriginal
      check "dark:" && tIcon && "has its clear pixels", the alphaData of tCopy is the alphaData of tOriginal, true
      check "revIcons'" && tIcon && "is not changed", the imageData of tOriginal is tOriginals[tIcon], true
   end repeat

   -- every icon of the toolbar shows on the dark window now, whichever
   -- stack it comes from
   repeat with b = 1 to the number of buttons of group "Toolbar" of card 1 of stack kEditor
      put item b of tIcons into tIcon
      if tIcon is 0 then next repeat
      put copyOf(tIcon) into tCopy
      if tCopy is empty then put the long id of image id tIcon of stack "revIcons" into tCopy
      put howFar(tCopy) into tFar
      check "dark: the" && the short name of button b of group "Toolbar" of card 1 of stack kEditor && "button's icon stands out (" & tFar & ")", \
            tFar >= kIconContrast, true
      check "dark: its icon is the same", the icon of button b of group "Toolbar" of card 1 of stack kEditor, tIcon
   end repeat

   -- a second time: no more of them
   darkIcons true
   check "dark, a second time: still one of each", the number of controls of the owner of copyOf(205006), the number of items of kIcons

   -- light again: they go, and so does their group
   darkIcons false
   check "light again: no copies", copies(), empty
   check "light again: no group is left for them", there is a group "oxtbDarkIcons" of card 1 of stack kEditor, false

   -- and made once more
   darkIcons true
   check "dark again: a copy of each", copies(), kIcons & comma
   check "dark again: a light one", howFar(copyOf(205006)) >= kIconContrast, true
end checkTheEditor

-- which of the icons the window has a copy of
function copies
   local tIcon, tCopies
   repeat for each item tIcon in kIcons
      if copyOf(tIcon) is not empty then put tIcon & comma after tCopies
   end repeat
   return tCopies
end copies

-- how far, of 255, the lightness of pImage's pixels is at most from the
-- dark window's, drawn on it (0 when there is no such image)
function howFar pImage
   local tData, tAlpha, tLight, tShown, tFar, i
   if pImage is empty then return 0
   put the imageData of pImage into tData
   put the alphaData of pImage into tAlpha
   put 0 into tFar
   repeat with i = 1 to the number of bytes of tAlpha
      put byteToNum(byte i of tAlpha) / 255 into tShown
      if tShown is 0 then next repeat
      put (299 * byteToNum(byte i * 4 - 2 of tData) + 587 * byteToNum(byte i * 4 - 1 of tData) \
            + 114 * byteToNum(byte i * 4 of tData)) / 1000 into tLight
      put max(tFar, abs(tLight - kDarkGrey) * tShown) into tFar
   end repeat
   return round(tFar)
end howFar
