script "oxtb7UiTourLookTest"
-- The screenshot tour's look at a window (tools/ci/ui-tour.livecodescript):
-- a control's words under another control drawn in front of them, and
-- words that start past the window's left edge, and a control a locked
-- group cuts off. Its overlap check read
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
   check "a check box on a heading's last letters covers them", tourOverlapsIn(tLines), \
         tourControlName(tHeading) & tab & "under" && tourControlName(tBox)
   set the left of tBox to item 3 of the formattedRect of word 1 to -1 of tHeading + 4
   put lookOf(tHeading) & lookOf(tBox) into tLines
   check "the box after them does not", tourOverlapsIn(tLines), empty
   check "a field's words are inside it", tourInside(tourWordsRect(tHeading), the rect of tHeading), true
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
   -- a right-aligned label past the window's left edge
   put makeField("URL", "Custom URL Scheme", -40, 120, 60, 141, "right") into tLabel
   check "words before the window's left edge start past it", item 1 of tourWordsRect(tLabel) < -1, true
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

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check
