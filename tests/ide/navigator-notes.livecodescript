script "oxtb7NavigatorNotesTest"
-- Development > Plugins > Navigator, the plugin Geoff Canyon wrote in 2003.
-- The notes on its About card (field "aboutBody") named Revolution, the IDE
-- it was written for; they name OXTB7, the IDE or the engine now
-- (tools/branding/patch_stacks.py). His name, his site, MetaCard and his
-- dated notes stay as he wrote them, and so does every script.
--
-- The patcher keeps each paragraph's length, and a paragraph's styles are
-- kept by where they start and end, not by the words they are on. So a
-- change made before a bold word must keep its length, or the bold moves
-- onto other letters ("Se" bold and "e the issue below" not): no bold may
-- start or end inside a word. A paragraph made shorter is padded with
-- spaces at its end, which must add no line to it.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/navigator-notes.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested (Plugins is beside it)
--    OXTB7_TEST_OUT  file to write the results to: a PASS, FAIL or SKIP
--                    line for each check, then DONE

local sOut, sStack

on startup
   try
      lock messages
      put $OXTB7_TOOLSET & "/../Plugins/Navigator.rev" into sStack
      put the short name of stack sStack into sStack
      -- opened with messages locked, so that its words are laid out and
      -- none of its handlers runs
      go invisible stack sStack
      checkTheWords
      checkTheBoldWords
      checkThePadding
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   quit 0
end startup

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check

-- with -ui the engine on Windows loads no fonts: every word measures 0
-- wide, so a check of where words end has nothing to check there. Such
-- a check says SKIP, which tools/ci/ide_checks.py takes on Windows only.
function textIsMeasured
   return measureText("Words to measure", me) > 0
end textIsMeasured

command skip pName
   put "SKIP" && pName & ": this engine measures no text with -ui" & return after sOut
end skip

function notes
   return the text of field "aboutBody" of card 1 of stack sStack
end notes

-- how many times pPhrase is in pText, letter case and all
function occurrences pText, pPhrase
   local tCount, tAt, tSkip
   set the caseSensitive to true
   put 0 into tCount
   put 0 into tSkip
   repeat forever
      put offset(pPhrase, pText, tSkip) into tAt
      if tAt is 0 then exit repeat
      add 1 to tCount
      add tAt + length(pPhrase) - 1 to tSkip
   end repeat
   return tCount
end occurrences

command checkTheWords
   local tNotes
   put notes() into tNotes
   check "the notes have words", length(tNotes) > 10000, true
   repeat for each item tGone in "Revolution,Starter Kit,licensed copy"
      check "the notes no longer say" && tGone, occurrences(tNotes, tGone), 0
   end repeat
   -- each sentence that named Revolution, as it reads now
   repeat for each line tLine in \
         "1" & tab & "-- Navigator displays lists of OXTB7 objects: stacks, cards, groups, and controls." & return & \
         "1" & tab & "This feature works only in the old 2.0 IDE.  See the issue below." & return & \
         "2" & tab & "and selecting Edit Properties. This feature works only with OXTB7." & return & \
         "1" & tab & "In OXTB7, only properties all the objects have in common are active." & return & \
         "2" & tab & "this works on the selected controls in the OXTB7 (or MetaCard) environment --" & return & \
         "1" & tab & "In OXTB7, you can use Edit Properties" & return & \
         "1" & tab & "in the order returned by OXTB7 (or MetaCard) by holding down the Shift key" & return & \
         "1" & tab & "All looping and references are taken care of for you." & return & \
         "1" & tab & "Script capture only works in the 2.0 IDE, and" & return & \
         "1" & tab & "doesn't perform the same checks the OXTB7 IDE does before" & return & \
         "1" & tab & "If it helps you develop in OXTB7 or with MetaCard, please go to www.inspiredlogic.com"
      set the itemDelimiter to tab
      check "the notes say:" && item 2 of tLine, occurrences(tNotes, item 2 of tLine), item 1 of tLine
   end repeat
   -- what the author wrote of himself and of the IDEs of his day stays
   set the itemDelimiter to comma
   repeat for each item tKept in "Geoff Canyon,www.inspiredlogic.com,If you need this to work in 1.1.1,MetaCard"
      check "the notes still say" && tKept, occurrences(tNotes, tKept) > 0, true
   end repeat
end checkTheWords

command checkTheBoldWords
   local tPlain, tPattern, tCut, tBold, tStart, tEnd
   put the htmlText of field "aboutBody" of card 1 of stack sStack into tPlain
   put occurrences(tPlain, "<b>") into tBold
   -- where each bold run starts and ends, with every other tag gone
   replace "<b>" with numToChar(1) in tPlain
   replace "</b>" with numToChar(2) in tPlain
   put replaceText(tPlain, "<[^>]*>", empty) into tPlain
   replace "&quot;" with quote in tPlain
   replace "&lt;" with "<" in tPlain
   replace "&gt;" with ">" in tPlain
   replace "&amp;" with "&" in tPlain
   put "[A-Za-z0-9][" & numToChar(1) & numToChar(2) & "][A-Za-z0-9]" into tPattern
   repeat for each line tLine in tPlain
      if matchChunk(tLine, "(" & tPattern & ")", tStart, tEnd) then
         -- the words around it, with [ where a bold run starts, ] where it ends
         put char max(1, tStart - 30) to tEnd + 30 of tLine into tLine
         replace numToChar(1) with "[" in tLine
         replace numToChar(2) with "]" in tLine
         put tLine & return after tCut
      end if
   end repeat
   check "the notes have bold words", tBold > 50, true
   check "no bold word starts or ends inside a word", tCut, empty
end checkTheBoldWords

command checkThePadding
   if textIsMeasured() then
      checkTheMeasuredPadding
   else
      skip "the spaces a paragraph ends with add no line to it"
   end if
end checkThePadding

command checkTheMeasuredPadding
   local tField, tHeight, tTrimmed, tPadded, tAdded
   put the long id of field "aboutBody" of card 1 of stack sStack into tField
   check "the notes are laid out", the formattedHeight of tField > 10000, true
   put 0 into tPadded
   repeat with i = 1 to the number of lines of field "aboutBody" of card 1 of stack sStack
      if char -1 of line i of field "aboutBody" of card 1 of stack sStack is not space then next repeat
      add 1 to tPadded
      put the formattedHeight of line i of field "aboutBody" of card 1 of stack sStack into tHeight
      -- the notes are not saved: the stack is read and closed
      repeat while char -1 of line i of field "aboutBody" of card 1 of stack sStack is space
         delete char -1 of line i of field "aboutBody" of card 1 of stack sStack
      end repeat
      put the formattedHeight of line i of field "aboutBody" of card 1 of stack sStack into tTrimmed
      if tTrimmed is not tHeight then
         put i & ":" && tHeight && "high, not" && tTrimmed & return after tAdded
      end if
   end repeat
   check "paragraphs end with spaces", tPadded > 5, true
   check "the spaces a paragraph ends with add no line to it", tAdded, empty
end checkTheMeasuredPadding
