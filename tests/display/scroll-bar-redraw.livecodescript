script "oxtb7ScrollBarRedrawTest"
-- A scroll bar that a script turns on, in a stack with acceleratedRendering,
-- is drawn where its field or group is scrolled to.
--
-- With acceleratedRendering the engine keeps pictures of a card's controls,
-- and a scroll bar of a field or a group asks for its control's picture to
-- be drawn again (engine/src/scrolbar.cpp, redrawall). One that came with a
-- saved or a copied control did; one made by setting the vScrollbar or the
-- hScrollbar (engine/src/exec-interface-control.cpp, control.cpp) did not,
-- so its slider stayed a step behind the text and left bits of itself: the
-- Script Editor's Documentation pane (LittleNemo's report on a Raspberry
-- Pi, forum p28022).
--
-- A field and a group are given their scroll bars and scrolled several
-- times. After each, the scroll bar's pixels on the screen (import snapshot
-- from window) must be those the window has when acceleratedRendering is
-- off and all of it is drawn again. On the released 7.4.5 engine the two
-- fields' scroll bars are not; the group's, and a copied field's, are.
--
-- Run by tools/ci/display_checks.py with the standalone engine and a
-- display (CI: xvfb-run), not with -ui, as it needs a real window:
--
--    standalone-community tests/display/scroll-bar-redraw.livecodescript
--
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

constant kStack = "oxtb7ScrollBarRedraw"
constant kPicture = "oxtb7ScrollBarRedrawPicture"
-- each scroll bar's control, scroll, and what to call it
constant kBars = "Text,vScroll,a field's vScrollbar;Wide,hScroll,a field's hScrollbar;Box,vScroll,a group's vScrollbar;Box,hScroll,a group's hScrollbar;Copy,vScroll,a copied field's vScrollbar"
local sOut

on startup
   send "redrawRun" to me in 200 milliseconds
end startup

on redrawRun
   local tBars, tShown, tRight
   try
      -- (a screen that is not 96 dpi, as Xvfb's is not, gives another scale)
      if the usePixelScaling and the platform is "Linux" then set the pixelScale to 1
      buildStack
      -- as the screen has them, then the same with all of it drawn again
      -- each time (turning the pictures off and on again gives the scroll
      -- bars theirs, so that is not done between two scrolls)
      put kBars into tBars
      replace ";" with return in tBars
      put scrolledBars(tBars) into tShown
      set the acceleratedRendering of stack kStack to false
      wait 500 milliseconds with messages
      put scrolledBars(tBars) into tRight
      repeat with i = 1 to the number of lines of tBars
         checkBar line i of tBars, line i of tShown, line i of tRight
      end repeat
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end redrawRun

command buildStack
   local tText, tLine
   repeat with i = 1 to 200
      put "Line" && i & return after tText
   end repeat
   repeat 60 times
      put "a wide line of words " after tLine
   end repeat
   create invisible stack kStack
   set the defaultStack to kStack
   set the rect of stack kStack to 200, 200, 640, 500
   set the acceleratedRendering of stack kStack to true
   -- (the pictures are kept in squares, and one with a bit of the text in it
   -- is drawn again when the text scrolls: small ones leave the bar its own)
   set the compositorTileSize of stack kStack to 16
   create field "Text"
   set the rect of field "Text" to 10, 10, 160, 150
   put tText into field "Text"
   set the scrollbarWidth of field "Text" to 32
   create field "Wide"
   set the rect of field "Wide" to 180, 10, 420, 150
   set the dontWrap of field "Wide" to true
   put tLine into field "Wide"
   set the scrollbarWidth of field "Wide" to 32
   create graphic "Large"
   set the style of graphic "Large" to "rectangle"
   set the rect of graphic "Large" to 10, 160, 900, 900
   group graphic "Large"
   set the name of the last group to "Box"
   set the lockLocation of group "Box" to true
   set the rect of group "Box" to 10, 160, 160, 290
   set the scrollbarWidth of group "Box" to 32
   create invisible stack kPicture
   show stack kStack
   wait 1 second with messages
   -- the scroll bars come while the stack shows, as the IDE's do
   set the defaultStack to kStack
   set the vScrollbar of field "Text" to true
   set the hScrollbar of field "Wide" to true
   set the vScrollbar of group "Box" to true
   set the hScrollbar of group "Box" to true
   copy field "Text" to this card
   set the name of the last field to "Copy"
   set the topLeft of field "Copy" to 180, 160
   wait 500 milliseconds with messages
end buildStack

-- A line for each scroll bar: its pixels at five scrolls, as items
function scrolledBars pBars
   local tFound, tControl, tScroll, tPixels
   repeat for each line tBar in pBars
      put the long id of control (item 1 of tBar) of stack kStack into tControl
      put item 2 of tBar into tScroll
      put empty into tPixels
      repeat for each item tTo in "150,40,300,10,220"
         if tScroll is "vScroll" then set the vScroll of tControl to tTo
         else set the hScroll of tControl to tTo
         wait 200 milliseconds with messages
         put barPixels(tControl, tScroll) & comma after tPixels
      end repeat
      put tPixels & return after tFound
   end repeat
   return tFound
end scrolledBars

command checkBar pBar, pShown, pRight
   local tWrong, tBefore, tMoved, tWhat
   put item 3 of pBar into tWhat
   put 0 into tMoved
   repeat with i = 1 to 5
      if item i of pShown is not item i of pRight then put i & space after tWrong
      if item i of pRight is not tBefore then add 1 to tMoved
      put item i of pRight into tBefore
   end repeat
   check tWhat && "is redrawn at each scroll (wrong at:" && (word 1 to -1 of tWrong) & ")", tWrong is empty
   check tWhat && "moves with the scroll (" & tMoved && "of 5)", tMoved = 5
end checkBar

-- The pixels of the scroll bar in the window, without its edges
function barPixels pControl, pScroll
   local tRect, tPicture, tData, tWidth, tPixels, tSaved
   put the rect of pControl into tRect
   if pScroll is "vScroll" then put item 3 of tRect - 32 into item 1 of tRect
   else put item 4 of tRect - 32 into item 2 of tRect
   put the defaultStack into tSaved
   set the defaultStack to kPicture
   import snapshot from window (the windowID of stack kStack)
   put the long id of the last image of this card into tPicture
   put the imageData of tPicture into tData
   put the width of tPicture into tWidth
   repeat with tY = item 2 of tRect + 3 to item 4 of tRect - 4
      put byte (tY * tWidth + item 1 of tRect + 3) * 4 + 1 to (tY * tWidth + item 3 of tRect - 3) * 4 of tData after tPixels
   end repeat
   delete tPicture
   set the defaultStack to tSaved
   return base64Encode(sha1Digest(tPixels))
end barPixels

command check pWhat, pOK
   if pOK then
      put "PASS" && pWhat & return after sOut
   else
      put "FAIL" && pWhat & return after sOut
   end if
end check
