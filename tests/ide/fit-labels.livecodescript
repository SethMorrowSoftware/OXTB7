script "oxtb7FitLabelsTest"
-- Labels the IDE's windows cut off on Linux and Windows, whose fonts are
-- wider than the macOS ones the windows were laid out with: as each card
-- of the Standalone Settings or Find and Replace opens, a label whose
-- words need a little more room is made wider where nothing is
-- (oxtbFitLabels in revfrontscriptlibrary). A user's stack is not
-- touched, and is sent no message it was not sent before.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/fit-labels.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut

on startup
   try
      checkFitLabels
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

command checkFitLabels
   lock messages
   get the name of stack ($OXTB7_TOOLSET & "/libraries/revfrontscriptlibrary.livecodescript")
   start using stack "revfrontscriptlibrary"
   unlock messages
   checkALookAlike
   checkAUsersStack
   checkTheStandaloneSettings
end checkFitLabels

-- a stack named as Find and Replace is, with a label of each kind
command checkALookAlike
   local tCard, tRect, tWidth
   lock messages
   create stack "revSearch"
   set the defaultStack to "revSearch"
   set the rect of stack "revSearch" to 100,100,500,500
   put the long id of card 1 of stack "revSearch" into tCard
   -- room to the right
   makeLabel "checkbox", "Free label with room", "10,10", 10
   -- right-aligned, room to the left
   makeLabel "field", "Right-aligned label", "150,40", 10
   set the textAlign of field "Right-aligned label" to "right"
   -- a button right beside it
   makeLabel "checkbox", "Blocked label here", "10,70", 10
   create button "Neighbour"
   set the rect of button "Neighbour" to item 3 of the rect of button "Blocked label here" + 2, 70, item 3 of the rect of button "Blocked label here" + 62, 90
   -- a hidden button beside it
   makeLabel "checkbox", "Label by a hidden one", "10,100", 10
   create button "Hidden"
   set the rect of button "Hidden" to item 3 of the rect of button "Label by a hidden one" + 2, 100, item 3 of the rect of button "Label by a hidden one" + 62, 120
   hide button "Hidden"
   -- a field below it whose top touches its bottom by two pixels
   makeLabel "checkbox", "Label over a field", "10,130", 10
   create field "Below"
   set the rect of field "Below" to 10, 148, 380, 180
   -- centred: left as it is
   makeLabel "field", "Centred label words", "10,190", 10
   set the textAlign of field "Centred label words" to "center"
   -- more than kOxtbFitMost short
   makeLabel "checkbox", "A label far too short for its many words", "10,220", 60
   -- at the window's right edge
   makeLabel "checkbox", "Label at the edge", "0,250", 10
   put the width of button "Label at the edge" into tWidth
   set the rect of button "Label at the edge" to 398 - tWidth, 250, 398, 270
   -- two panes in one place, shown one at a time
   repeat for each item tPane in "Pane A,Pane B"
      create group tPane
      set the lockLoc of group tPane to true
      set the rect of group tPane to 0, 280, 400, 340
   end repeat
   makeLabel "checkbox", "Label in pane A", "10,290", 10, "Pane A"
   create button "In pane B" in group "Pane B"
   set the rect of button "In pane B" to item 3 of the rect of button "Label in pane A" + 2, 290, item 3 of the rect of button "Label in pane A" + 62, 310
   -- a card that is not open
   create card "Second"
   makeLabel "checkbox", "Label on a closed card", "10,10", 10
   go card 1 of stack "revSearch"
   unlock messages

   put saveRects(the long id of card "Second" of stack "revSearch") into tRect
   dispatch "oxtbFitLabels" to stack "revfrontscriptlibrary" with the long id of card "Second" of stack "revSearch"
   check "a card that is not open is not measured", saveRects(the long id of card "Second" of stack "revSearch"), tRect
   put saveRects(tCard) into tRect
   dispatch "oxtbFitLabels" to stack "revfrontscriptlibrary" with tCard
   fits "a label with room is widened", the long id of button "Free label with room" of tCard, true, "10"
   fits "a right-aligned one is widened to the left", the long id of field "Right-aligned label" of tCard, true, \
         item 4 of line lineOf("field", "Right-aligned label", tRect) of tRect
   fits "one beside a button is left as it is", the long id of button "Blocked label here" of tCard, false, "10"
   fits "one beside a hidden button is widened", the long id of button "Label by a hidden one" of tCard, true, "10"
   fits "one over a field touching its bottom is widened", the long id of button "Label over a field" of tCard, true, "10"
   fits "a centred one is left as it is", the long id of field "Centred label words" of tCard, false, "10"
   fits "one far too short is left as it is", the long id of button "A label far too short for its many words" of tCard, false, "10"
   fits "one at the window's edge is left as it is", the long id of button "Label at the edge" of tCard, false, empty
   fits "one beside a control in another pane is widened", the long id of button "Label in pane A" of tCard, true, "10"
   check "the button beside a label is not moved", the rect of button "Neighbour" of tCard, \
         item 2 to 5 of line lineOf("button", "Neighbour", tRect) of tRect
   check "the label beside it keeps its rect", the rect of button "Blocked label here" of tCard, \
         item 2 to 5 of line lineOf("button", "Blocked label here", tRect) of tRect
   check "a label keeps its height", the height of button "Free label with room" of tCard, 20
   -- fitting again changes nothing
   put saveRects(tCard) into tRect
   dispatch "oxtbFitLabels" to stack "revfrontscriptlibrary" with tCard
   check "fitting twice changes nothing more", saveRects(tCard), tRect

   -- as the card opens: queued, and fitted once it is open
   lock messages
   go card "Second" of stack "revSearch"
   unlock messages
   dispatch "oxtbFitLabelsLater" to stack "revfrontscriptlibrary" with the long id of card "Second" of stack "revSearch"
   check "an opening card of Find and Replace is queued", "oxtbFitPendingLabels" is in the pendingMessages, true
   wait 50 milliseconds with messages
   fits "and fitted when it is open", the long id of button "Label on a closed card" of card "Second" of stack "revSearch", true, "10"
   check "nothing is left queued", "oxtbFitPendingLabels" is in the pendingMessages, false
   lock messages
   close stack "revSearch"
   delete stack "revSearch"
   unlock messages
end checkALookAlike

-- a user's stack with the same cut label
command checkAUsersStack
   local tRect
   lock messages
   create stack "My Find Window"
   set the defaultStack to "My Find Window"
   set the rect of stack "My Find Window" to 100,100,500,500
   makeLabel "checkbox", "Free label with room", "10,10", 10
   go stack "My Find Window"
   unlock messages
   put the rect of button "Free label with room" of stack "My Find Window" into tRect
   dispatch "oxtbFitLabelsLater" to stack "revfrontscriptlibrary" with the long id of card 1 of stack "My Find Window"
   check "a user's opening card queues no message", "oxtbFitPendingLabels" is in the pendingMessages, false
   dispatch "oxtbFitLabels" to stack "revfrontscriptlibrary" with the long id of card 1 of stack "My Find Window"
   check "a user's stack is not changed", the rect of button "Free label with room" of stack "My Find Window", tRect
   lock messages
   close stack "My Find Window"
   unlock messages
end checkAUsersStack

-- the Standalone Settings themselves: on the Windows and OS X panes, every
-- one-line label that needs a little room, and has it, fits once its card
-- is open (on macOS each did already), and no other control moves. (Which
-- labels have room depends on the fonts: on Linux on ARM, "field id 1307"
-- of the OS X pane needs room a neighbour takes.)
command checkTheStandaloneSettings
   local tCard, tBefore, tNeeds, tNeedsBefore, tCut, tMoved
   lock messages
   get the name of stack ($OXTB7_TOOLSET & "/palettes/revstandalonesettings.rev")
   go stack "revStandaloneSettings"
   repeat for each item tPane in "Windows,OS X"
      go card tPane of stack "revStandaloneSettings"
      put the long id of card tPane of stack "revStandaloneSettings" into tCard
      put saveRects(tCard) into tBefore
      put empty into tNeedsBefore
      repeat with i = 1 to the number of controls of tCard
         put oxtbFitNeeds(the long id of control i of tCard) & return after tNeedsBefore
      end repeat
      dispatch "oxtbFitLabels" to stack "revfrontscriptlibrary" with tCard
      put empty into tCut
      put empty into tMoved
      repeat with i = 1 to the number of controls of tCard
         put oxtbFitNeeds(the long id of control i of tCard) into tNeeds
         if tNeeds > 0 and tNeeds <= 40 and hasRoom(the long id of control i of tCard, tNeeds) then put the name of control i of tCard & ";" after tCut
         if the rect of control i of tCard is item 2 to 5 of line i of tBefore then next repeat
         -- (a group that is not locked grows round its controls)
         if word 1 of the name of control i of tCard is "group" and not the lockLoc of control i of tCard then next repeat
         if line i of tNeedsBefore > 0 and line i of tNeedsBefore <= 40 and tNeeds is 0 then next repeat
         put the name of control i of tCard & ";" after tMoved
      end repeat
      check tPane & ": no label that has room is cut by a little", tCut, empty
      check tPane & ": only a label that needed room changed, and fits", tMoved, empty
   end repeat
   go card "Stacks" of stack "revStandaloneSettings"
   dispatch "oxtbFitLabels" to stack "revfrontscriptlibrary" with the long id of card "Stacks" of stack "revStandaloneSettings"
   check "Stacks: destroyStack fits", oxtbFitNeeds(the long id of button "destroyStack" of card "Stacks" of stack "revStandaloneSettings"), 0
   go card "Copy Files" of stack "revStandaloneSettings"
   dispatch "oxtbFitLabels" to stack "revfrontscriptlibrary" with the long id of card "Copy Files" of stack "revStandaloneSettings"
   check "Copy Files: Copy Referenced Files fits", oxtbFitNeeds(the long id of button "Copy Referenced Files" of card "Copy Files" of stack "revStandaloneSettings"), 0
   close stack "revStandaloneSettings"
   unlock messages
end checkTheStandaloneSettings

-- whether pControl could take pNeeds pixels beside it, on the side its
-- words grow to: inside the window, and not blocked (oxtbFitBlocked)
function hasRoom pControl, pNeeds
   local tStrip, tStack
   put the long id of the owner of the owner of pControl into tStack
   repeat while word 1 of tStack is not "stack"
      put the long id of the owner of tStack into tStack
   end repeat
   put the rect of pControl into tStrip
   switch the textAlign of pControl
      case "right"
         put item 1 of tStrip into item 3 of tStrip
         subtract pNeeds from item 1 of tStrip
         if item 1 of tStrip < 0 then return false
         break
      case "center"
         return false
      default
         put item 3 of tStrip into item 1 of tStrip
         add pNeeds to item 3 of tStrip
         if item 3 of tStrip > the width of tStack then return false
   end switch
   return not oxtbFitBlocked(the long id of this card of tStack, pControl, tStrip)
end hasRoom

-- a label pNeeds pixels (and oxtbFitNeeds' two) narrower than its words,
-- at pTopLeft, 20 pixels high, on the defaultStack's current card or in
-- its group pGroup
command makeLabel pKind, pName, pTopLeft, pNeeds, pGroup
   local tWidth
   if pKind is "field" then
      if pGroup is empty then
         create field pName
      else
         create field pName in group pGroup
      end if
      set the lockText of field pName to true
      set the dontWrap of field pName to true
      set the text of field pName to pName
      set the rect of field pName to item 1 of pTopLeft, item 2 of pTopLeft, item 1 of pTopLeft + 400, item 2 of pTopLeft + 20
      put the formattedWidth of field pName - item 1 of the margins of field pName + the borderWidth of field pName - pNeeds into tWidth
      set the rect of field pName to item 1 of pTopLeft, item 2 of pTopLeft, item 1 of pTopLeft + tWidth, item 2 of pTopLeft + 20
   else
      if pGroup is empty then
         create button pName
      else
         create button pName in group pGroup
      end if
      set the style of button pName to pKind
      set the rect of button pName to item 1 of pTopLeft, item 2 of pTopLeft, item 1 of pTopLeft + 400, item 2 of pTopLeft + 20
      put the formattedWidth of button pName - item 1 of the margins of button pName - pNeeds into tWidth
      set the rect of button pName to item 1 of pTopLeft, item 2 of pTopLeft, item 1 of pTopLeft + tWidth, item 2 of pTopLeft + 20
   end if
end makeLabel

-- whether pControl (a long id) fits its words, after oxtbFitLabels was
-- asked to fit it, and (unless pKept is empty) whether its left or right
-- edge is where it was: pKept is its old left for a label widened to the
-- right, its old right for one widened to the left
command fits pName, pControl, pFits, pKept
   local tFits
   put oxtbFitNeeds(pControl) is 0 into tFits
   check pName, tFits, pFits
   if pKept is empty or not pFits then exit fits
   if the textAlign of pControl is "right" then
      check pName & " (its right edge is kept)", item 3 of the rect of pControl, pKept
   else
      check pName & " (its left edge is kept)", item 1 of the rect of pControl, pKept
   end if
end fits

-- a line for each control of pCard: its kind and name, then its rect
function saveRects pCard
   local tOut
   repeat with i = 1 to the number of controls of pCard
      put word 1 of the name of control i of pCard & "/" & the short name of control i of pCard & "," & the rect of control i of pCard & return after tOut
   end repeat
   return tOut
end saveRects

function lineOf pKind, pName, pRects
   return lineOffset(pKind & "/" & pName & ",", pRects)
end lineOf

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check
