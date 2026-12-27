script "CoreStringsDeletedCharacters"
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

-- A text with a character that the platform's own 256 lack (here a Chinese one)
-- is held as Unicode, and stays so when that character is taken out again. It is
-- the same then as a text that never had one. It was not, once something had
-- looked at its characters, and never with the formSensitive.

-- Something looks at the characters of a text
private command lookAt @pText, pLook
   switch pLook
      case "a character"
         get char 1 of pText
         break
      case "the number of characters"
         get the number of chars of pText
         break
      case "a codepoint"
         get codepoint 2 of pText
         break
      case "the number of codepoints"
         get the number of codepoints of pText
         break
      case "a code unit"
         get codeunit 1 of pText
         break
      case "a word"
         get word 1 of pText
         break
      case "an item"
         get item 1 of pText
         break
   end switch
end lookAt

-- pText is "answer", whatever asks
private command assertAnswer pWhat, @pText, pCase, pForm
   local tFound, tArray, tPlain, tError

   -- (These two belong to the handler that sets them.)
   set the caseSensitive to pCase
   set the formSensitive to pForm
   put comma && pWhat & ", caseSensitive" && pCase & ", formSensitive" && pForm into pWhat

   TestAssert "is" & pWhat, pText is "answer"
   TestAssert "is, the other way" & pWhat, "answer" is pText
   TestAssert "is not" & pWhat, not (pText is not "answer")
   TestAssert "is not a longer one" & pWhat, pText is not "answers"
   TestAssert "is not another" & pWhat, pText is not "answes"
   TestAssert "is in" & pWhat, pText is in "an answer to"
   TestAssert "begins with" & pWhat, "answers" begins with pText
   TestAssert "ends with" & pWhat, "an answer" ends with pText
   TestAssert "offset" & pWhat, offset(pText, "an answer to") is 4
   TestAssert "itemOffset" & pWhat, itemOffset(pText, "one,answer,two") is 2
   TestAssert "lineOffset" & pWhat, lineOffset(pText, "one" & return & "answer") is 2
   TestAssert "wordOffset" & pWhat, wordOffset(pText, "an answer to") is 2
   TestAssert "is among the items of" & pWhat, pText is among the items of "one,answer,two"
   TestAssert "is among the lines of" & pWhat, pText is among the lines of ("one" & return & "answer")
   TestAssert "is among the words of" & pWhat, pText is among the words of "an answer to"

   put "no" into tFound
   switch pText
      case "answer"
         put "yes" into tFound
         break
   end switch
   TestAssert "switch" & pWhat, tFound is "yes"

   put "yes" into tArray["answer"]
   TestAssert "key of an array" & pWhat, tArray[pText] is "yes"
   TestAssert "is among the keys of" & pWhat, pText is among the keys of tArray

   put "an answer to" into tPlain
   try
      replace pText with "end" in tPlain
   catch tError
      put "an error" into tPlain
   end try
   TestAssert "replace" & pWhat, tPlain is "an end to"
end assertAnswer

on TestTextWithoutItsSpecialCharacter
   local tText, tCase, tForm, tLook

   repeat for each item tCase in "false,true"
      repeat for each item tForm in "false,true"
         repeat for each item tLook in "nothing,a character,the number of characters,a codepoint,the number of codepoints,a code unit,a word,an item"
            put numToCodepoint(20013) & "answer" into tText
            delete char 1 of tText
            lookAt tText, tLook
            assertAnswer "after a look at" && tLook, tText, tCase, tForm
         end repeat
      end repeat
   end repeat
end TestTextWithoutItsSpecialCharacter

-- The other ways to take a character out
on TestSpecialCharacterTakenOut
   local tText, tCase, tForm

   repeat for each item tCase in "false,true"
      repeat for each item tForm in "false,true"
         put "ans" & numToCodepoint(20013) & "wer" into tText
         replace numToCodepoint(20013) with empty in tText
         lookAt tText, "a character"
         assertAnswer "replaced with nothing", tText, tCase, tForm

         put "ans" & numToCodepoint(20013) & "er" into tText
         put "w" into char 4 of tText
         lookAt tText, "a character"
         assertAnswer "changed into another", tText, tCase, tForm

         put "answer" & numToCodepoint(20013) into tText
         put char 1 to 6 of tText into tText
         lookAt tText, "a character"
         assertAnswer "a part without it", tText, tCase, tForm
      end repeat
   end repeat
end TestSpecialCharacterTakenOut

-- A text of one character, as a delimiter
on TestDelimiterWithoutItsSpecialCharacter
   local tText

   put numToCodepoint(20013) & ";" into tText
   delete char 1 of tText
   lookAt tText, "a character"
   set the itemDelimiter to tText
   TestAssert "the itemDelimiter", the number of items of "a;b;c" is 3
   set the lineDelimiter to tText
   TestAssert "the lineDelimiter", the number of lines of "a;b;c" is 3
end TestDelimiterWithoutItsSpecialCharacter

-- The name of a control and the value of a property
on TestNameAndValueWithoutTheirSpecialCharacter
   local tName, tValue, tError, tStack

   put numToCodepoint(20013) & "answer" into tName
   delete char 1 of tName
   lookAt tName, "a character"
   put numToCodepoint(20013) & "false" into tValue
   delete char 1 of tValue
   lookAt tValue, "a character"
   TestAssert "is a boolean", tValue is a boolean

   put the defaultStack into tStack
   create invisible stack "DeletedCharacters"
   set the defaultStack to "DeletedCharacters"
   create button "answer"
   set the uWords["answer"] of button "answer" to "found"
   TestAssert "there is a control of that name", there is a button tName
   TestAssert "a key of a custom property set", the uWords[tName] of button "answer" is "found"
   put "none" into tError
   try
      set the visible of button "answer" to tValue
   catch tError
      put "an error" into tError
   end try
   TestAssert "a property that is true or false", tError is "none" and the visible of button "answer" is false
   set the defaultStack to tStack
   delete stack "DeletedCharacters"
end TestNameAndValueWithoutTheirSpecialCharacter

-- To replace a character that a text can't have changes nothing. It stopped the
-- script, once something had looked at that character.
on TestReplaceSpecialCharacterThatIsNotThere
   local tText, tPattern, tLook, tCase, tForm, tError

   repeat for each item tCase in "false,true"
      repeat for each item tForm in "false,true"
         repeat for each item tLook in "nothing,a character,the number of characters,a codepoint"
            put numToCodepoint(20013) into tPattern
            lookAt tPattern, tLook
            put "an answer" into tText
            put "none" into tError
            set the caseSensitive to tCase
            set the formSensitive to tForm
            try
               replace tPattern with "#" in tText
            catch tError
               put "an error" into tError
            end try
            TestAssert "after a look at" && tLook & ", caseSensitive" && tCase & ", formSensitive" && tForm, tText is "an answer" and tError is "none"
         end repeat
      end repeat
   end repeat
end TestReplaceSpecialCharacterThatIsNotThere

-- What a text with a special character is equal to, and what not, is as before
on TestSpecialCharacters
   local tText

   put "e" & numToCodepoint(0x301) into tText
   TestAssert "an e and an accent are an e with an accent", tText is numToCodepoint(0xE9)
   lookAt tText, "the number of codepoints"
   TestAssert "also after a look at them", tText is numToCodepoint(0xE9)
   TestAssert "they are no e", tText is not "e"
   TestAssert "a Chinese character is no k", numToCodepoint(20013) is not "k"
   TestAssert "one in front of a k is one more", numToCodepoint(20013) & "k" is not "k"
   TestAssert "a Greek letter in front of a k is one more", numToCodepoint(0x3B1) & "k" is not "k"
   put numToCodepoint(20013) & "ke" & numToCodepoint(0x301) into tText
   delete char 1 of tText
   lookAt tText, "a character"
   TestAssert "an accent is still one without the Chinese character", tText is "k" & numToCodepoint(0xE9)
   set the formSensitive to true
   TestAssert "with the formSensitive an e and an accent are two", tText is not "k" & numToCodepoint(0xE9)
end TestSpecialCharacters
