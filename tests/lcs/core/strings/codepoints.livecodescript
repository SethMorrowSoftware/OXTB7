script "CoreStringsCodepoints"
/*
Copyright (C) 2026 OXTB7 contributors.

This file is part of OXTB7.

OXTB7 is free software; you can redistribute it and/or modify it under
the terms of the GNU General Public License v3 as published by the Free
Software Foundation.

OXTB7 is distributed in the hope that it will be useful, but WITHOUT ANY
WARRANTY; without even the implied warranty of MERCHANTABILITY or
FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License
for more details.

You should have received a copy of the GNU General Public License
along with OXTB7.  If not see <http://www.gnu.org/licenses/>.  */

-- An emoji is one codepoint, and takes two code units in the text. What stands
-- behind it was looked for as if it were two codepoints: "codepoint 4" of "ab",
-- an emoji and "cd" was empty or "c", "codepoint 5" was "c" or "cd".

-- 128512 and 127881 are emoji, 97 to 102 are "a" to "f", 20013 is a Chinese
-- character: one code unit, but not one of the platform's own 256 characters.
constant kTexts = "128512,97,98,99;97,98,128512,99,100,101,102;97,98,99,128512;128512,127881,97,128512,98,99;128512;97,20013,98"

private function textOf pNumbers
   local tText, tNumber

   repeat for each item tNumber in pNumbers
      put numToCodepoint(tNumber) after tText
   end repeat
   return tText
end textOf

-- (This walks through a text in a way of its own, which was always right.)
private function numbersOf pText
   local tNumbers, tCodepoint

   repeat for each codepoint tCodepoint in pText
      put codepointToNum(tCodepoint) & comma after tNumbers
   end repeat
   if tNumbers is not empty then delete the last char of tNumbers
   return tNumbers
end numbersOf

on TestCodepointBehindEmoji
   local tNumbers, tText, tCount, i, j

   repeat with j = 1 to 6
      set the itemDelimiter to ";"
      put item j of kTexts into tNumbers
      set the itemDelimiter to comma
      put the number of items of tNumbers into tCount

      -- each asked of a text that nothing has looked at before
      repeat with i = 1 to tCount
         put textOf(tNumbers) into tText
         TestAssert "codepoint" && i && "of" && tNumbers & ", asked first", numbersOf(codepoint i of tText) is item i of tNumbers
         put textOf(tNumbers) into tText
         TestAssert "codepoint" && 0 - i && "of" && tNumbers & ", asked first", numbersOf(codepoint (0 - i) of tText) is item (0 - i) of tNumbers
         put textOf(tNumbers) into tText
         TestAssert "codepoint 2 to" && i && "of" && tNumbers & ", asked first", numbersOf(codepoint 2 to i of tText) is item 2 to i of tNumbers
      end repeat

      -- and one after the other
      put textOf(tNumbers) into tText
      repeat with i = 1 to tCount
         TestAssert "codepoint" && i && "of" && tNumbers, numbersOf(codepoint i of tText) is item i of tNumbers
         TestAssert "codepoint" && 0 - i && "of" && tNumbers, numbersOf(codepoint (0 - i) of tText) is item (0 - i) of tNumbers
         TestAssert "codepoint 1 to" && i && "of" && tNumbers, numbersOf(codepoint 1 to i of tText) is item 1 to i of tNumbers
         TestAssert "codepoint" && i && "to -1 of" && tNumbers, numbersOf(codepoint i to -1 of tText) is item i to -1 of tNumbers
      end repeat
      TestAssert "the last codepoint of" && tNumbers, numbersOf(the last codepoint of tText) is item -1 of tNumbers
      TestAssert "the number of codepoints of" && tNumbers, the number of codepoints of tText is tCount
      TestAssert "a codepoint behind the end of" && tNumbers, codepoint tCount + 1 of tText is empty
      TestAssert "codepoints over the end of" && tNumbers, numbersOf(codepoint tCount to tCount + 3 of tText) is item -1 of tNumbers
      TestAssert "the text is still" && tNumbers, numbersOf(tText) is tNumbers
   end repeat
end TestCodepointBehindEmoji

on TestChangeCodepointBehindEmoji
   local tNumbers, tWanted, tText, i, j

   repeat with j = 1 to 6
      set the itemDelimiter to ";"
      put item j of kTexts into tNumbers
      set the itemDelimiter to comma
      repeat with i = 1 to the number of items of tNumbers
         put tNumbers into tWanted
         put 120 into item i of tWanted
         put textOf(tNumbers) into tText
         put "x" into codepoint i of tText
         TestAssert "put into codepoint" && i && "of" && tNumbers, numbersOf(tText) is tWanted

         put tNumbers into tWanted
         put "120," before item i of tWanted
         put textOf(tNumbers) into tText
         put "x" before codepoint i of tText
         TestAssert "put before codepoint" && i && "of" && tNumbers, numbersOf(tText) is tWanted

         put tNumbers into tWanted
         put ",120" after item i of tWanted
         put textOf(tNumbers) into tText
         put "x" after codepoint i of tText
         TestAssert "put after codepoint" && i && "of" && tNumbers, numbersOf(tText) is tWanted

         put tNumbers into tWanted
         delete item i of tWanted
         put textOf(tNumbers) into tText
         delete codepoint i of tText
         TestAssert "delete codepoint" && i && "of" && tNumbers, numbersOf(tText) is tWanted
      end repeat
   end repeat
end TestChangeCodepointBehindEmoji

-- An accent that is a codepoint of its own is one character with its letter, also
-- when the codepoints of the text were read before. (The second time, only the
-- first part of the text was searched for accents. From then on the "e" and its
-- accent were two characters, and the text was not the same as the one with an
-- e-acute any more.)
on TestCodepointsKeepAccents
   local tText, tLook, tWord

   repeat for each item tLook in "nothing,a codepoint,two codepoints,the words"
      put "Cafe" & numToCodepoint(769) & "s" into tText
      switch tLook
         case "a codepoint"
            get codepoint 1 of tText
            break
         case "two codepoints"
            get codepoint 1 of tText
            get codepoint 2 of tText
            break
         case "the words"
            repeat for each trueWord tWord in tText
               get tWord
            end repeat
            break
      end switch
      TestAssert "the number of chars, after" && tLook, the number of chars of tText is 5
      TestAssert "char 4, after" && tLook, numbersOf(char 4 of tText) is "101,769"
      TestAssert "char 5, after" && tLook, char 5 of tText is "s"
      TestAssert "the text with an e-acute is the same, after" && tLook, tText is "Caf" & numToCodepoint(233) & "s"
      TestAssert "the number of codepoints, after" && tLook, the number of codepoints of tText is 6
   end repeat
end TestCodepointsKeepAccents

-- The sign before and behind a found text was looked up by the place of a code
-- unit, as if that were the place of a codepoint: right only for the second look.
on TestParagraphsBehindEmoji
   local tText, tLook, tMany

   repeat for each item tMany in "1,3"
      repeat for each item tLook in "nothing,a character"
         put empty into tText
         repeat tMany times
            put numToCodepoint(128512) after tText
         end repeat
         put return & "second" & return & "third" & return & "fourth" after tText
         if tLook is "a character" then get char 1 of tText
         TestAssert "the second is among the paragraphs behind" && tMany && "emoji, after" && tLook, "second" is among the paragraphs of tText

         put numToCodepoint(128512) & "x" & return & "second" & return & "third" into tText
         if tLook is "a character" then get char 1 of tText
         TestAssert "a part of the second is not, after" && tLook, "secon" is not among the paragraphs of tText

         set the wholeMatches to true
         put numToCodepoint(128512) & "x" & return & "second" & return & "third" into tText
         if tLook is "a character" then get char 1 of tText
         TestAssert "paragraphOffset of the second, after" && tLook, paragraphOffset("second", tText) is 2
         put numToCodepoint(128512) & "x" & return & "second" & return & "third" into tText
         if tLook is "a character" then get char 1 of tText
         TestAssert "paragraphOffset of the third, after" && tLook, paragraphOffset("third", tText) is 3
         set the wholeMatches to false
      end repeat
   end repeat
end TestParagraphsBehindEmoji

-- The words are found by code units too. This was right, and stays so.
on TestTrueWordsBehindEmoji
   local tText, tWord, tWords

   put numToCodepoint(128512) && "one two" & numToCodepoint(127881) & "three" && numToCodepoint(128512) && "four" into tText
   repeat for each trueWord tWord in tText
      put tWord & comma after tWords
   end repeat
   TestAssert "each trueWord", tWords is "one,two,three,four,"
   TestAssert "the number of trueWords", the number of trueWords of tText is 4
   TestAssert "trueWord 3", trueWord 3 of tText is "three"
   TestAssert "the last trueWord", the last trueWord of tText is "four"
   TestAssert "trueWordOffset", trueWordOffset("four", tText) is 4
end TestTrueWordsBehindEmoji
