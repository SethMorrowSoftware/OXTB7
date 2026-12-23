script "oxtb7UiTourLookTest"
-- The screenshot tour's look at a window (tools/ci/ui-tour.livecodescript):
-- a control's words under another control drawn in front of them, and
-- words that start past the window's left edge, and a control a locked
-- group cuts off, and an icon that does not show on what it is drawn on
-- (tourIconFar: black arrows on a dark grey window). Its overlap check read
-- each control's rect with the wrong item delimiter, so it never found
-- two controls on each other; these checks give it controls that are,
-- and controls that only look as if they might be.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/ui-tour-look.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested (not used: the tour is
--                    the repository's)
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut

on startup
   try
      checkTheLook
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

command checkTheLook
   local tTour
   -- the tour, beside this test in the repository; loaded as a library,
   -- so it does not start a tour (that is its openStack's)
   put the effective filename of me into tTour
   set the itemDelimiter to "/"
   delete item -3 to -1 of tTour
   set the itemDelimiter to comma
   put "/tools/ci/ui-tour.livecodescript" after tTour
   lock messages
   get the name of stack tTour
   unlock messages
   start using stack "oxtbUiTour"
   checkTheLines
   checkControls
   checkIcons
end checkTheLook

-- tourOverlapsIn, given the lines tourLookAt keeps: owner, words' rect,
-- name, drawn rect
command checkTheLines
   local tLines
   put lookLine("group 1", "10,10,100,30", "A", "0,0,120,40") & lookLine("group 1", "50,10,150,30", "B", "50,10,150,30") into tLines
   check "words under a control in front of them are found", tourOverlapsIn(tLines), "A" & tab & "under B"
   put lookLine("group 1", "50,10,150,30", "B", "50,10,150,30") & lookLine("group 1", "10,10,100,30", "A", "200,200,210,210") into tLines
   check "only the one in front covers", tourOverlapsIn(tLines), empty
   put lookLine("group 1", "10,10,100,30", "A", "0,0,120,40") & lookLine("group 2", "50,10,150,30", "B", "50,10,150,30") into tLines
   check "controls of two groups are not compared", tourOverlapsIn(tLines), empty
   put lookLine("group 1", "10,10,100,30", "A", "0,0,120,40") & lookLine("group 1", "98,10,150,30", "B", "98,10,150,30") into tLines
   check "2 pixels each way is not covering", tourOverlapsIn(tLines), empty
   put lookLine("group 1", "10,10,100,30", "A", "0,0,120,40") & lookLine("group 1", "50,10,150,30", "B", empty) into tLines
   check "a control that draws nothing covers nothing", tourOverlapsIn(tLines), empty
   put lookLine("card 1", "10,10,100,30", "A", "0,0,120,40") & lookLine("card 1", "50,10,150,30", "B", "50,10,150,30") \
         & lookLine("card 1", "120,10,200,30", "C", "100,10,200,30") into tLines
   check "each one covered is found", tourOverlapsIn(tLines), "A" & tab & "under B" & return & "B" & tab & "under C"
end checkTheLines

function lookLine pOwner, pWords, pName, pDrawn
   return pOwner & tab & pWords & tab & pName & tab & pDrawn & return
end lookLine

-- tourWordsRect and tourDrawnRect of real controls, in a stack of the
-- test's: a heading with a check box of no words on its words (the
-- Android pane's In App Purchasing), and one with the box after them;
-- two labels whose fields overlap and whose words do not; a right-aligned
-- label in a field that starts past the window
command checkControls
   local tStack, tHeading, tBox, tLines, tLabel
   lock messages
   create stack "oxtbTourLookTest"
   set the defaultStack to "oxtbTourLookTest"
   set the rect of stack "oxtbTourLookTest" to 100, 100, 500, 400
   go stack "oxtbTourLookTest"
   unlock messages
   put the long id of stack "oxtbTourLookTest" into tStack
   put makeField("Heading", "In App Purchasing", 16, 10, 241, 31, "left") into tHeading
   create button "Box"
   put it into tBox
   set the style of tBox to "checkbox"
   set the label of tBox to " "
   set the rect of tBox to item 3 of the formattedRect of word 1 to -1 of tHeading - 10, 10, \
         item 3 of the formattedRect of word 1 to -1 of tHeading + 12, 33
   put lookOf(tHeading) & lookOf(tBox) into tLines
   checkMeasured "a check box on a heading's last letters covers them", tourOverlapsIn(tLines), \
         tourControlName(tHeading) & tab & "under" && tourControlName(tBox)
   set the left of tBox to item 3 of the formattedRect of word 1 to -1 of tHeading + 4
   put lookOf(tHeading) & lookOf(tBox) into tLines
   check "the box after them does not", tourOverlapsIn(tLines), empty
   checkMeasured "a field's words are inside it", tourInside(tourWordsRect(tHeading), the rect of tHeading), true
   check "and narrower than it", item 3 of tourWordsRect(tHeading) < item 3 of the rect of tHeading, true
   check "a check box's words, its box and label, are inside it", tourInside(tourWordsRect(tBox), the rect of tBox), true
   check "and are what is drawn of it", tourDrawnRect(tBox), tourWordsRect(tBox)
   check "a label field with no border draws only its words", tourDrawnRect(tHeading), tourWordsRect(tHeading)
   set the showBorder of tHeading to true
   check "with one, all of it", tourDrawnRect(tHeading), the rect of tHeading
   set the showBorder of tHeading to false
   -- two labels a row apart, each field taller than its words
   put makeField("Camera", "Camera", 20, 60, 140, 84, "right") & return \
         & makeField("Autofocus", "Camera Autofocus", 20, 78, 140, 102, "right") into tLines
   put lookOf(line 1 of tLines) & lookOf(line 2 of tLines) into tLines
   check "labels whose fields overlap and words do not are not found", tourOverlapsIn(tLines), empty
   -- a ball a sample threw over a button's words: the ink there is the
   -- ball's, so the button's is not measured (macOS, the Balls sample)
   local tPush, tBall
   create button "Create Balls"
   put it into tPush
   set the rect of tPush to 210, 200, 390, 250
   create graphic "Ball"
   put it into tBall
   set the style of tBall to "oval"
   set the opaque of tBall to true
   set the rect of tBall to 250, 190, 350, 290
   checkMeasured "a shape in front of a button's words is drawn over them", tourDrawnOver(tPush, tourWordsRect(tPush)), true
   set the rect of tBall to 10, 250, 40, 280
   check "one beside them is not", tourDrawnOver(tPush, tourWordsRect(tPush)), false
   set the rect of tBall to 250, 190, 350, 290
   set the visible of tBall to false
   check "a hidden one is not", tourDrawnOver(tPush, tourWordsRect(tPush)), false
   set the visible of tBall to true
   set the layer of tBall to 1
   check "nor one behind the button", tourDrawnOver(tPush, tourWordsRect(tPush)), false
   delete tBall
   delete tPush
   -- a right-aligned label past the window's left edge
   put makeField("URL", "Custom URL Scheme", -40, 120, 60, 141, "right") into tLabel
   checkMeasured "words before the window's left edge start past it", item 1 of tourWordsRect(tLabel) < -1, true
   set the rect of tLabel to 10, 120, 200, 141
   check "words inside it do not", item 1 of tourWordsRect(tLabel) >= 0, true
   -- a check box a little wider than the locked group it is in (the
   -- Message Box's), and one in a scrolling group
   checkGroupsCut
   -- (closed, not deleted: the engine crashes on quitting after a stack
   -- that was the defaultStack is deleted)
   lock messages
   close stack "oxtbTourLookTest"
   unlock messages
end checkControls

-- tourShownWidth: the part of a control its locked groups show
command checkGroupsCut
   local tGroup, tBox, tOther
   create group "Cut"
   put it into tGroup
   set the lockLoc of tGroup to true
   set the rect of tGroup to 10, 200, 150, 240
   create button "A check box its group cuts" in tGroup
   put it into tBox
   set the style of tBox to "checkbox"
   set the rect of tBox to 20, 205, 170, 225
   create button "Other" in tGroup
   put it into tOther
   set the rect of tOther to 20, 226, 60, 238
   check "a locked group shows only its part of a control", tourShownWidth(tBox), 130
   check "a control inside it shows all its width", tourShownWidth(tOther), 40
   set the lockLoc of tGroup to false
   check "an unlocked group is not counted", tourShownWidth(tBox), 150
   set the lockLoc of tGroup to true
   set the vScrollbar of tGroup to true
   check "nor a scrolling one", tourShownWidth(tBox), 150
   set the vScrollbar of tGroup to false
   check "a control in no group shows all of it", tourShownWidth(urlLabel()), the width of urlLabel()
end checkGroupsCut

-- tourIconFar, in a picture of a card of the test's, dark grey: icons in
-- a stack of their own (found where the engine looks: no stack but the
-- button's names them), black and white, in buttons the check reads and
-- buttons it leaves out
command checkIcons
   local tIcons, tBlack, tWhite, tClear, tButton, tFar, tGroup
   lock messages
   -- the picture tourIconFar reads one of the card into, as the tour's
   -- openStack makes it (tourCatchErrors)
   set the defaultStack to "oxtbUiTour"
   if there is not an image "oxtbUiTourPicture" of card 1 of stack "oxtbUiTour" then
      create invisible image "oxtbUiTourPicture"
   end if
   create invisible stack "oxtbTourIcons"
   set the defaultStack to "oxtbTourIcons"
   put iconImage("black", 17) into tBlack
   put iconImage("white", 255) into tWhite
   put iconImage("clear", empty) into tClear
   create stack "oxtbTourIconTest"
   set the defaultStack to "oxtbTourIconTest"
   set the rect of stack "oxtbTourIconTest" to 100, 100, 400, 300
   set the backgroundColor of stack "oxtbTourIconTest" to "40,40,40"
   go stack "oxtbTourIconTest"
   unlock messages
   put iconButton("Black", tBlack, 10, 10, 34, 34) into tButton
   put tourIconFar("icons-1", tButton) into tFar
   check "a black icon on dark grey is found (" & tFar & ")", tFar > 0 and tFar < 45, true
   put iconButton("White", tWhite, 50, 10, 74, 34) into tButton
   put tourIconFar("icons-2", tButton) into tFar
   check "a white one is not (" & tFar & ")", tFar >= 45, true
   put iconButton("Clear", tClear, 90, 10, 114, 34) into tButton
   check "one that draws nothing is 0 apart, and left out", tourIconFar("icons-3", tButton), 0
   put iconButton("Disabled", tBlack, 130, 10, 154, 34) into tButton
   disable tButton
   check "a disabled one is left out", tourIconFar("icons-4", tButton), empty
   create group "Disabled group"
   put it into tGroup
   create button "In a disabled group" in tGroup
   put iconButtonOf(it, tBlack, 170, 10, 194, 34) into tButton
   disable tGroup
   check "so is one in a disabled group", tourIconFar("icons-5", tButton), empty
   put iconButton("Bar", tBlack, 10, 100, 290, 110) into tButton
   check "and one wider than an icon (a bar)", tourIconFar("icons-6", tButton), empty
   -- the icon's place, not all of the button: a white graphic under the
   -- button's left end, away from its icon
   create graphic "White"
   set the style of it to "rectangle"
   set the opaque of it to true
   set the lineSize of it to 0
   set the backgroundColor of it to "255,255,255"
   set the rect of it to 10, 50, 22, 74
   put iconButton("Wide", tBlack, 10, 50, 70, 74) into tButton
   put tourIconFar("icons-7", tButton) into tFar
   check "only where the icon is drawn is read (" & tFar & ")", tFar > 0 and tFar < 45, true
   check "the engine's search finds the icon's size", tourIconSize(tButton), "8,8"
   lock messages
   close stack "oxtbTourIconTest"
   unlock messages
end checkIcons

-- an 8 by 8 image of the defaultStack: a cross of grey pLevel on a clear
-- ground, or all clear (pLevel empty); its id
function iconImage pName, pLevel
   local tData, tAlpha
   create invisible image pName
   set the width of it to 8
   set the height of it to 8
   repeat with y = 0 to 7
      repeat with x = 0 to 7
         if pLevel is not empty and (x is 3 or x is 4 or y is 3 or y is 4) then
            put numToByte(0) & numToByte(pLevel) & numToByte(pLevel) & numToByte(pLevel) after tData
            put numToByte(255) after tAlpha
         else
            put numToByte(0) & numToByte(0) & numToByte(0) & numToByte(0) after tData
            put numToByte(0) after tAlpha
         end if
      end repeat
   end repeat
   set the imageData of it to tData
   set the alphaData of it to tAlpha
   return the id of it
end iconImage

-- a button of the defaultStack that is its icon alone: no words, no
-- border, not opaque
function iconButton pName, pIcon, pLeft, pTop, pRight, pBottom
   create button pName
   return iconButtonOf(the long id of it, pIcon, pLeft, pTop, pRight, pBottom)
end iconButton

function iconButtonOf pButton, pIcon, pLeft, pTop, pRight, pBottom
   set the style of pButton to "transparent"
   set the showName of pButton to false
   set the showBorder of pButton to false
   set the opaque of pButton to false
   set the icon of pButton to pIcon
   set the rect of pButton to pLeft, pTop, pRight, pBottom
   return the long id of pButton
end iconButtonOf

function urlLabel
   return the long id of field "URL" of this card of stack "oxtbTourLookTest"
end urlLabel

-- a locked one-line label field of the defaultStack, by its long id
function makeField pName, pText, pLeft, pTop, pRight, pBottom, pAlign
   create field pName
   set the lockText of it to true
   set the dontWrap of it to true
   set the showBorder of it to false
   set the opaque of it to false
   set the textAlign of it to pAlign
   set the text of it to pText
   set the rect of it to pLeft, pTop, pRight, pBottom
   return the long id of it
end makeField

-- a control's line as tourLookAt keeps it
function lookOf pControl
   return word 5 to -1 of pControl & tab & tourWordsRect(pControl) & tab & tourControlName(pControl) & tab \
         & tourDrawnRect(pControl) & return
end lookOf

function tourInside pRect, pBox
   return item 1 of pRect >= item 1 of pBox and item 2 of pRect >= item 2 of pBox \
         and item 3 of pRect <= item 3 of pBox and item 4 of pRect <= item 4 of pBox
end tourInside

-- with -ui the engine on Windows loads no fonts: every word measures 0
-- wide, so a check of where words end has nothing to check there. Such
-- a check says SKIP, which tools/ci/ide_checks.py takes on Windows only.
function textIsMeasured
   return measureText("Words to measure", me) > 0
end textIsMeasured

command skip pName
   put "SKIP" && pName & ": this engine measures no text with -ui" & return after sOut
end skip

command checkMeasured pName, pGot, pWanted
   if textIsMeasured() then
      check pName, pGot, pWanted
   else
      skip pName
   end if
end checkMeasured

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check
