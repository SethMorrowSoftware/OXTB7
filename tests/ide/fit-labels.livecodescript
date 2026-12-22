script "oxtb7FitLabelsTest"
-- Labels the IDE's windows cut off on Linux and Windows, whose fonts are
-- wider than the macOS ones the windows were laid out with: as each card
-- of the Standalone Settings, Find and Replace or the Message Box opens,
-- a label whose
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
   checkTheMessageBox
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
   -- a heading with a check box of no words on its last word, one with
   -- a neighbour where the box would go, and a check box with words
   makeLabel "field", "A heading under a box", "10,350", -60
   create button "Box on a heading"
   set the style of button "Box on a heading" to "checkbox"
   set the label of button "Box on a heading" to " "
   set the rect of button "Box on a heading" to the formattedWidth of field "A heading under a box" - 10, 350, \
         the formattedWidth of field "A heading under a box" + 12, 370
   makeLabel "field", "A blocked heading", "10,375", -60
   create button "Box on a blocked heading"
   set the style of button "Box on a blocked heading" to "checkbox"
   set the showName of button "Box on a blocked heading" to false
   set the rect of button "Box on a blocked heading" to the formattedWidth of field "A blocked heading" - 10, 375, \
         the formattedWidth of field "A blocked heading" + 12, 395
   create button "By the blocked box"
   set the rect of button "By the blocked box" to item 3 of the rect of button "Box on a blocked heading" + 4, 375, \
         item 3 of the rect of button "Box on a blocked heading" + 64, 395
   makeLabel "field", "A heading under words", "200,350", -60
   create button "Box with words"
   set the style of button "Box with words" to "checkbox"
   set the rect of button "Box with words" to 200 + the formattedWidth of field "A heading under words" - 10, 350, 398, 370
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
   if textIsMeasured() then
      fits "one far too short is left as it is", the long id of button "A label far too short for its many words" of tCard, false, "10"
   else
      skip "one far too short is left as it is"
   end if
   fits "one at the window's edge is left as it is", the long id of button "Label at the edge" of tCard, false, empty
   fits "one beside a control in another pane is widened", the long id of button "Label in pane A" of tCard, true, "10"
   check "the button beside a label is not moved", the rect of button "Neighbour" of tCard, \
         item 2 to 5 of line lineOf("button", "Neighbour", tRect) of tRect
   check "the label beside it keeps its rect", the rect of button "Blocked label here" of tCard, \
         item 2 to 5 of line lineOf("button", "Blocked label here", tRect) of tRect
   check "a label keeps its height", the height of button "Free label with room" of tCard, 20
   checkMeasured "a box of no words on a heading's words is moved past them", \
         item 1 of the rect of button "Box on a heading" of tCard, \
         item 3 of the formattedRect of word 1 to -1 of field "A heading under a box" of tCard + 4
   checkMeasured "and keeps its size and height", item 2 to 4 of the rect of button "Box on a heading" of tCard, \
         350 & comma & item 3 of the formattedRect of word 1 to -1 of field "A heading under a box" of tCard + 26 & comma & 370
   check "one whose place is taken is left as it is", the rect of button "Box on a blocked heading" of tCard, \
         item 2 to 5 of line lineOf("button", "Box on a blocked heading", tRect) of tRect
   check "a check box with words is left as it is", the rect of button "Box with words" of tCard, \
         item 2 to 5 of line lineOf("button", "Box with words", tRect) of tRect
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
   checkLockedGroups
   lock messages
   close stack "revSearch"
   delete stack "revSearch"
   unlock messages
end checkALookAlike

-- A label that fits its own rect but sticks out of the locked group it
-- is in, which cuts its words off there: measured by what the group
-- shows, widened, and the group widened with it, its other controls kept
-- where they are (also in a group of one control, which a script that
-- sizes the group sizes its control with)
command checkLockedGroups
   local tCard, tLabel, tOther, tOtherRect, tGroup, tRect, tOnly, tOnlyGroup
   lock messages
   create card "Grouped"
   put the long id of card "Grouped" of stack "revSearch" into tCard
   create group "Cut group"
   put the long id of group "Cut group" of tCard into tGroup
   set the lockLoc of tGroup to true
   set the rect of tGroup to 4, 4, 396, 60
   makeLabel "checkbox", "A label its group cuts off", "10,10", 0, "Cut group"
   create button "Other in group" in group "Cut group"
   set the rect of button "Other in group" to 10, 35, 80, 55
   put the long id of button "A label its group cuts off" of tCard into tLabel
   put the rect of button "Other in group" of tCard into tOtherRect
   set the rect of tGroup to 4, 4, item 3 of the rect of tLabel - 10, 60
   create group "One group"
   put the long id of group "One group" of tCard into tOnlyGroup
   set the lockLoc of tOnlyGroup to true
   set the rect of tOnlyGroup to 4, 80, 396, 110
   makeLabel "checkbox", "The only control of its group", "10,84", 0, "One group"
   put the long id of button "The only control of its group" of tCard into tOnly
   put the rect of tOnly into tRect
   set the rect of tOnlyGroup to 4, 80, item 3 of tRect - 10, 110
   set the rect of tOnly to tRect
   go card "Grouped" of stack "revSearch"
   unlock messages
   check "a label its locked group cuts off needs room", oxtbFitNeeds(tLabel) > 0, true
   check "its group's right edge before", item 3 of the rect of tGroup < item 3 of the rect of tLabel, true
   dispatch "oxtbFitLabels" to stack "revfrontscriptlibrary" with tCard
   check "it fits once fitted", oxtbFitNeeds(tLabel), 0
   check "its group shows the whole label", item 3 of the rect of tGroup >= item 3 of the rect of tLabel, true
   check "its group keeps its left, top and bottom", item 1 to 2 of the rect of tGroup & comma & item 4 of the rect of tGroup, "4,4,60"
   check "the group's other control is not moved", the rect of button "Other in group" of tCard, tOtherRect
   check "the only control of a group fits", oxtbFitNeeds(tOnly), 0
   check "it keeps its left, top and bottom", item 1 to 2 of the rect of tOnly & comma & item 4 of the rect of tOnly, \
         item 1 to 2 of tRect & comma & item 4 of tRect
   check "and its group shows all of it", item 3 of the rect of tOnlyGroup >= item 3 of the rect of tOnly, true
   lock messages
   go card 1 of stack "revSearch"
   unlock messages
end checkLockedGroups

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
   checkTheAndroidPane
   close stack "revStandaloneSettings"
   unlock messages
end checkTheStandaloneSettings

-- The Android pane: its URL Scheme label inside the window, a label for
-- its box for push notifications' sender ID, and its In App Purchasing
-- heading's box beside the heading's words, not on them
command checkTheAndroidPane
   local tCard, tLabel, tField, tLike, tCount, tBox, tWords
   go card "Android" of stack "revStandaloneSettings"
   put the long id of card "Android" of stack "revStandaloneSettings" into tCard
   check "Android: the URL Scheme label says URL Scheme", word 1 to -1 of field "Custom Url Scheme Label" of tCard, "URL Scheme"
   check "Android: its words start inside the window", \
         item 1 of the formattedRect of word 1 to -1 of field "Custom Url Scheme Label" of tCard >= 0, true
   check "Android: its input field keeps its name", there is a field "Custom URL Scheme" of tCard, true
   check "Android: the push sender ID box has no label before the pane opens", \
         there is a field "Push Sender ID Label" of tCard, false
   dispatch "oxtbFitLabels" to stack "revfrontscriptlibrary" with tCard
   check "Android: it has one once it is open", there is a field "Push Sender ID Label" of tCard, true
   if there is not a field "Push Sender ID Label" of tCard then exit checkTheAndroidPane
   put the long id of field "Push Sender ID Label" of tCard into tLabel
   put the long id of field "Push Sender ID" of tCard into tField
   put the long id of field "Status Bar Icon Label" of tCard into tLike
   check "Android: it says Push Sender ID", field "Push Sender ID Label" of tCard, "Push Sender ID"
   check "Android: it is in the box's group", the long id of the owner of tLabel, the long id of the owner of tField
   check "Android: it is beside the box, as the Status Bar Icon's label is beside its own", \
         item 3 of the rect of tLabel & comma & item 2 of the rect of tLabel, \
         item 3 of the rect of tLike & comma & item 2 of the rect of tField - 1
   -- (when it is not, the answer names every property the two differ in:
   -- where the test's output is all there is to go by, that says which
   -- part of the copy did not take)
   local tGot, tWanted, tMine, tIts, tKey
   put the textAlign of tLabel && the lockText of tLabel && the dontWrap of tLabel && the traversalOn of tLabel into tGot
   put the textAlign of tLike && the lockText of tLike && the dontWrap of tLike && the traversalOn of tLike into tWanted
   if tGot is not tWanted then
      put the properties of tLabel into tMine
      put the properties of tLike into tIts
      put "; they differ in" after tGot
      repeat for each key tKey in tIts
         if tMine[tKey] is not tIts[tKey] then put space & tKey & "=" & tMine[tKey] & "/" & tIts[tKey] after tGot
      end repeat
   end if
   check "Android: it is right-aligned and locked, as that label is", tGot, tWanted
   check "Android: it fits", oxtbFitNeeds(tLabel), 0
   check "Android: and its words are in the window", item 1 of the formattedRect of word 1 to -1 of tLabel >= 0, true
   dispatch "oxtbFitLabels" to stack "revfrontscriptlibrary" with tCard
   put 0 into tCount
   repeat with i = 1 to the number of fields of tCard
      if the short name of field i of tCard is "Push Sender ID Label" then add 1 to tCount
   end repeat
   check "Android: opening it again makes no second label", tCount, 1
   put the long id of button "In App Purchasing" of group "In App Purchasing" of tCard into tBox
   put the formattedRect of word 1 to -1 of field "Icon Label" of group "In App Purchasing" of tCard into tWords
   check "Android: the In App Purchasing box is after its heading's words", item 1 of the rect of tBox >= item 3 of tWords, true
   check "Android: and inside the window", item 3 of the rect of tBox <= the width of stack "revStandaloneSettings", true
end checkTheAndroidPane

-- The Message Box's check boxes that show the IDE's own globals, pending
-- messages and scripts: their words name the IDE (not Revolution), and
-- each fits once its card is open, where it had room
command checkTheMessageBox
   local tCard, tBox, tMode
   lock messages
   get the name of stack ($OXTB7_TOOLSET & "/palettes/revmessagebox.rev")
   -- (its preOpenStack runs even with messages locked, and stops without
   -- the IDE's preferences; the window opens all the same)
   try
      go stack "Message Box"
   end try
   check "Message Box: it opened", the mode of stack "Message Box" > 0, true
   set the itemDelimiter to "|"
   repeat for each line tLine in "Global Variables|Show Revolution Variables|Show the IDE's own Variables" & return & \
         "pendingMessages|Show Revolution Messages|Show the IDE's own Messages" & return & \
         "frontScripts|Show Revolution frontScripts|Show the IDE's own Front Scripts" & return & \
         "backScripts|Show Revolution backScripts|Show the IDE's own Back Scripts"
      put item 1 of tLine into tMode
      go card tMode of stack "Message Box"
      put the long id of card tMode of stack "Message Box" into tCard
      check "Message Box: " & tMode & " has its box", there is a button (item 2 of tLine) of tCard, true
      if there is not a button (item 2 of tLine) of tCard then next repeat
      put the long id of button (item 2 of tLine) of tCard into tBox
      check "Message Box: " & tMode & "'s box says", the label of tBox, item 3 of tLine
      dispatch "oxtbFitLabels" to stack "revfrontscriptlibrary" with tCard
      check "Message Box: " & tMode & "'s box fits", oxtbFitNeeds(tBox), 0
      set the itemDelimiter to comma
      check "Message Box: " & tMode & "'s box is in the window", \
            item 3 of the rect of tBox <= the width of stack "Message Box", true
      if word 1 of the owner of tBox is "group" then
         -- (when it does not, the answer carries the two rects and the
         -- width the box's words need)
         local tShown
         put item 3 of the rect of the owner of tBox >= item 3 of the rect of tBox into tShown
         if not tShown then put "; group" && the rect of the owner of tBox & ", box" && the rect of tBox & \
               ", its words need" && the formattedWidth of tBox & ", window" && the width of stack "Message Box" after tShown
         checkMeasured "Message Box: " & tMode & "'s box's group shows all of it", tShown, true
      end if
      set the itemDelimiter to "|"
   end repeat
   set the itemDelimiter to comma
   go card "Single Line" of stack "Message Box"
   close stack "Message Box"
   unlock messages
end checkTheMessageBox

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
