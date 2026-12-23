script "oxtb7PaletteTitleTest"
-- A palette that can be resized, with its decorations left as they are
-- (the Property Inspector), had no title bar under labwc, the Raspberry
-- Pi OS desktop: it could not be moved or closed (LittleNemo, forum
-- p27847). engine/src/lnxstack.cpp asks for a resizable window's title in
-- its Motif hints but not its border, and labwc gives a utility window
-- (a palette) no frame at all without one. A palette whose decorations a
-- script set (the Tools palette) asks for the border, and had its frame.
--
-- Each window's _MOTIF_WM_HINTS are read with xprop: a resizable palette
-- now asks for its border and its title; every other window asks for what
-- it did before.
--
-- Run by tools/ci/display_checks.py with the standalone engine and a
-- display (CI: xvfb-run), not with -ui, as it needs a real window:
--
--    standalone-community tests/display/palette-title.livecodescript
--
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE
--
-- Only on Linux, with xprop (x11-utils, which CI installs); elsewhere one
-- PASS line says there is nothing to check.

constant kBorder = 2
constant kResize = 4
constant kTitle = 8
constant kMenu = 16
constant kMinimize = 32
constant kMaximize = 64

local sOut

on startup
   send "paletteRun" to me in 200 milliseconds
end startup

on paletteRun
   try
      if the platform is not "Linux" then
         put "PASS not Linux: nothing to check" & return after sOut
      else if shell("command -v xprop") is empty then
         put "FAIL xprop is not installed (x11-utils)" & return after sOut
      else
         checkPalettes
      end if
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end paletteRun

command checkPalettes
   local tDecor
   -- the Property Inspector's case: a palette, resizable, decorations default
   put decorationsOf("palette", true, empty) into tDecor
   check "a resizable palette asks for its border", (tDecor bitAnd kBorder) is kBorder, true
   check "and for its title", (tDecor bitAnd kTitle) is kTitle, true
   check "and as before for its resize handles, window menu and maximize", \
         tDecor bitAnd (kResize + kMenu + kMaximize), kResize + kMenu + kMaximize
   check "and still no minimize button, as before", tDecor bitAnd kMinimize, 0
   -- as before
   check "a palette that cannot be resized: as before", \
         decorationsOf("palette", false, empty), kTitle + kBorder + kMenu
   check "a resizable toplevel window: as before", \
         decorationsOf("toplevel", true, empty), kResize + kTitle + kMenu + kMinimize + kMaximize
   check "a palette whose decorations a script set: as before", \
         decorationsOf("palette", true, "title,close"), kResize + kTitle + kBorder
end checkPalettes

-- The decorations a window of this kind asks the window manager for
function decorationsOf pMode, pResizable, pDecorations
   local tStack, tHints
   put "oxtb7PaletteTitle" into tStack
   if there is a stack tStack then delete stack tStack
   create invisible stack tStack
   set the width of stack tStack to 400
   set the height of stack tStack to 300
   set the resizable of stack tStack to pResizable
   -- a new stack's decorations are its own (title,menu,minimize,maximize,
   -- close); "default" leaves them to the engine, as the Inspector does
   if pDecorations is empty then put "default" into pDecorations
   set the decorations of stack tStack to pDecorations
   if pMode is "palette" then
      palette stack tStack
   else
      go stack tStack
   end if
   wait 300 milliseconds with messages
   put shell("xprop -id" && the windowID of stack tStack && "_MOTIF_WM_HINTS") into tHints
   close stack tStack
   delete stack tStack
   -- _MOTIF_WM_HINTS(_MOTIF_WM_HINTS) = 0x3, 0x24, 0x2c, 0x0, 0x0
   set the itemDelimiter to "="
   put item 2 of line 1 of tHints into tHints
   set the itemDelimiter to comma
   return baseConvert(char 3 to -1 of word 1 of item 3 of tHints, 16, 10)
end decorationsOf

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && pGot & ", wanted" && pWanted & return after sOut
   end if
end check
