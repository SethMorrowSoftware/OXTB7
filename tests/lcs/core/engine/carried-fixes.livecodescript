script "CoreEngineCarriedFixes"
/*
Copyright (C) 2026 the OXTB7 contributors.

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

-- Engine fixes carried over from OXT-Beyond. Each of the first four made
-- 7.4.5's engine exit on signal 11; the runner starts an engine for each
-- test, so one that crashes again fails alone.

on TestScreenPixelScaleWithOrWithoutADisplay
   -- with no display (-ui where no window system runs) there was no first
   -- display to read
   local tScale
   put the screenPixelScale into tScale
   TestAssert "the screenPixelScale is a number", tScale is a number
   TestAssert "the screenPixelScale is more than 0", tScale > 0
end TestScreenPixelScaleWithOrWithoutADisplay

on TestNextBackgroundOfACardWithNone
   local tError, tName
   create stack "CarriedFixesNoBackground"
   set the defaultStack to "CarriedFixesNoBackground"

   put empty into tError
   try
      do "put the short name of next background into tName"
   catch tError
   end try
   TestAssert "next background of a card with no background is an error, not a crash", tError is not empty

   put empty into tError
   try
      do "put the short name of previous background into tName"
   catch tError
   end try
   TestAssert "previous background of a card with no background is an error, not a crash", tError is not empty

   -- a card that has backgrounds still finds them
   create group "A"
   set the backgroundBehavior of group "A" to true
   create group "B"
   set the backgroundBehavior of group "B" to true
   do "put the short name of next background into tName"
   TestAssert "next background of a card with two", tName is among the items of "A,B"

   delete stack "CarriedFixesNoBackground"
end TestNextBackgroundOfACardWithNone

on TestPropertiesOfTheTemplateEPS
   local tProps
   do "put the properties of the templateEPS into tProps"
   TestAssert "the properties of the templateEPS is an array", tProps is an array
   TestAssert "it has a name", "name" is among the keys of tProps
end TestPropertiesOfTheTemplateEPS

on TestPropertiesOfTheTemplateVideoClip
   local tProps
   do "put the properties of the templateVideoClip into tProps"
   TestAssert "the properties of the templateVideoClip is an array", tProps is an array
   TestAssert "it has a name", "name" is among the keys of tProps
end TestPropertiesOfTheTemplateVideoClip

on TestPropertiesOfOtherObjectsAreWhole
   -- an object whose properties were always answered keeps every key
   local tProps
   create stack "CarriedFixesProps"
   set the defaultStack to "CarriedFixesProps"
   create button "B"
   put the properties of button "B" into tProps
   repeat for each item tKey in "name,style,label,visible,textFont,hilited,toolTip,menuMode"
      TestAssert "a button's properties have" && tKey, tKey is among the keys of tProps
   end repeat
   put the properties of the templateAudioClip into tProps
   TestAssert "the properties of the templateAudioClip", tProps is an array
   delete stack "CarriedFixesProps"
end TestPropertiesOfOtherObjectsAreWhole

on TestNumberOfCardsAfterAGoThatFindsNoCard
   create stack "CarriedFixesCards"
   set the defaultStack to "CarriedFixesCards"
   create card
   create card
   -- a background on the third card alone
   create group "G"
   set the backgroundBehavior of group "G" to true
   TestAssert "three cards", the number of cards is 3

   go to card 3 of bkgnd 1
   TestAssert "a go to a card the background has not says so", the result is "No such a card"
   TestAssert "the number of cards is still the stack's", the number of cards is 3
   go to card 1
   TestAssert "go to card 1 goes to the stack's first card", the number of this card is 1

   go to bkgnd 1
   TestAssert "after go to a background, the number of cards is the stack's", the number of cards is 3

   -- a card the background has is found as before
   go to card 1
   go to card 1 of bkgnd 1
   TestAssert "go to card 1 of the background goes to its card", the number of this card is 3
   TestAssert "and the number of cards is the stack's", the number of cards is 3

   delete stack "CarriedFixesCards"
end TestNumberOfCardsAfterAGoThatFindsNoCard

on TestFormatOfWholeNumbersPast32Bits
   -- a whole number past 32 bits came out as -2147483648 (2147483648 for
   -- %u, 80000000 for %x)
   TestAssert "%d of 3000000000", format("%d", 3000000000) is "3000000000"
   TestAssert "%i of 3000000000", format("%i", 3000000000) is "3000000000"
   TestAssert "%d of 2^40", format("%d", 2^40) is "1099511627776"
   TestAssert "%d of -2^40", format("%d", -(2^40)) is "-1099511627776"
   TestAssert "%d of -2147483649", format("%d", -2147483649) is "-2147483649"
   TestAssert "%u of 3000000000", format("%u", 3000000000) is "3000000000"
   TestAssert "%u of 4294967295", format("%u", 4294967295) is "4294967295"
   TestAssert "%x of 2^40", format("%x", 2^40) is "10000000000"
   TestAssert "%X of 3000000000", format("%X", 3000000000) is "B2D05E00"
   TestAssert "%o of 3000000000", format("%o", 3000000000) is "26264057000"
   TestAssert "%012d of 3000000000", format("%012d", 3000000000) is "003000000000"
   TestAssert "%-12d of 3000000000", format("%-12d|", 3000000000) is "3000000000  |"
   TestAssert "%+d of 3000000000", format("%+d", 3000000000) is "+3000000000"

   -- numbers that fit in 32 bits are as they always were
   TestAssert "%d of 0", format("%d", 0) is "0"
   TestAssert "%d of 42", format("%d", 42) is "42"
   TestAssert "%d of -42", format("%d", -42) is "-42"
   TestAssert "%d of 2147483647", format("%d", 2147483647) is "2147483647"
   TestAssert "%d of -2147483648", format("%d", -2147483648) is "-2147483648"
   TestAssert "%d of 1.5 rounds", format("%d", 1.5) is "2"
   TestAssert "%d of -1.5 rounds", format("%d", -1.5) is "-2"
   TestAssert "%d of 2.4 rounds", format("%d", 2.4) is "2"
   TestAssert "%u of -1", format("%u", -1) is "4294967295"
   TestAssert "%x of -1", format("%x", -1) is "ffffffff"
   TestAssert "%x of 255", format("%x", 255) is "ff"
   TestAssert "%5d of 42", format("%5d", 42) is "   42"
   -- (%hd of a value past 32 bits takes the old path too, and is what the
   -- processor's conversion leaves: 0 on x86, -1 on ARM, as before)
   TestAssert "%hd of 42", format("%hd", 42) is "42"
   TestAssert "%hd of 65537", format("%hd", 65537) is "1"
   TestAssert "%c of 65", format("%c", 65) is "A"
end TestFormatOfWholeNumbersPast32Bits

on TestSearchForAControlCharacter
   -- the search for a one-character needle read four bytes of it; run
   -- under AddressSanitizer in CI, this must not read past the needle
   local tText, tFile
   put "ab" & numToCodepoint(960) & tab & "cd" & tab & numToCodepoint(960) into tText
   TestAssert "offset of a tab in Unicode text", offset(tab, tText) is 4
   TestAssert "the second tab", offset(tab, tText, 4) is 3
   set the itemDelimiter to tab
   TestAssert "items of Unicode text by tab", the number of items in tText is 3
   TestAssert "the last item", codepointToNum(item -1 of tText) is 960
   TestAssert "no bell in it", offset(numToCodepoint(7), tText) is 0
   replace tab with "-" in tText
   TestAssert "replace a tab in Unicode text", char 4 of tText is "-" and char 7 of tText is "-"

   -- a text file's line endings are converted through the same search
   put the temporary folder & "/oxtb7-carried-fixes.txt" into tFile
   put "one" & numToChar(13) & numToChar(10) & "two" & numToChar(13) & numToChar(10) & "three" into url ("binfile:" & tFile)
   open file tFile for text read
   read from file tFile until EOF
   close file tFile
   delete file tFile
   TestAssert "a text file read has its three lines", the number of lines in it is 3
   TestAssert "the second line", line 2 of it is "two"
end TestSearchForAControlCharacter

on TestIsADateOfShortText
   -- the date parser read past the end of a short text; the answers are
   -- 7.4.5's
   TestAssert "a lone minus is not a date", "-" is not a date
   TestAssert "a lone plus is not a date", "+" is not a date
   TestAssert "empty is not a date", empty is not a date
   TestAssert "a slash is not a date", "/" is not a date
   TestAssert "a word is not a date", "hello" is not a date
   TestAssert "text past Latin-1 is not a date", numToCodepoint(960) is not a date
   TestAssert "the short date 12/21/26 is a date", "12/21/26" is a date
   TestAssert "a date between spaces is not a date", "  12/21/26  " is not a date
   local tDate
   put "12/21/26" into tDate
   convert tDate to dateItems
   TestAssert "the short date as dateItems", item 1 to 3 of tDate is "2026,12,21"
end TestIsADateOfShortText

on TestColourNameWithSpaces
   -- the spaces of a colour's name were taken out with a copy onto itself
   TestAssert "a name with a space is a colour", "light blue" is a color
   TestAssert "a name with two spaces", "light  goldenrod yellow" is a color or "light goldenrod yellow" is a color
   TestAssert "a name that is none", "light bluu" is not a color
   create stack "CarriedFixesColour"
   set the backColor of stack "CarriedFixesColour" to "Dark Olive Green"
   TestAssert "set by a name with spaces", the backColor of stack "CarriedFixesColour" is "Dark Olive Green"
   delete stack "CarriedFixesColour"
end TestColourNameWithSpaces

on TestGifWithRestoreToPreviousHasNoStrayPixels
   -- The canvas an animated GIF's frames are drawn on was not cleared, so
   -- a frame that "restores to previous" put back whatever the memory held
   -- before. gif/restore-to-previous.gif is 16x12: a whole red frame, then
   -- a green box of 6x6, then a blue one of 9x7, each restored to what was
   -- there before it (nothing). The blocks made and freed first are of the
   -- canvas's size and not clear, as memory a stack has used for a while is.
   local tDirty, tHeap, tIndex, tPath, tFrame, tAlpha, tPixel, tOpaque
   repeat 768
      put numToByte(255) & numToByte(17) & numToByte(34) & numToByte(51) after tDirty
   end repeat
   repeat with tIndex = 1 to 400
      put tDirty & tIndex into tHeap[tIndex]
   end repeat
   delete variable tHeap

   put the effective filename of me into tPath
   set the itemDelimiter to slash
   delete item -3 to -1 of tPath
   put tPath & "/inputFiles/gif/restore-to-previous.gif" into tPath
   set the itemDelimiter to comma

   create stack "CarriedFixesGif"
   set the defaultStack to "CarriedFixesGif"
   create image "P"
   put url ("binfile:" & tPath) into image "P"
   TestAssert "the GIF has three frames", the frameCount of image "P" is 3
   repeat with tFrame = 1 to 3
      set the currentFrame of image "P" to tFrame
      put the alphaData of image "P" into tAlpha
      put 0 into tOpaque
      repeat with tPixel = 1 to the number of bytes of tAlpha
         if byteToNum(byte tPixel of tAlpha) is not 0 then add 1 to tOpaque
      end repeat
      TestAssert "frame" && tFrame && "shows its own pixels and no others (" & tOpaque & ")", \
            tOpaque is item tFrame of "192,36,63"
   end repeat
   delete stack "CarriedFixesGif"
end TestGifWithRestoreToPreviousHasNoStrayPixels

on TestSecondsBeforeNineteenSeventyConvert
   -- A count of seconds before 1970 was rounded toward 0 on Linux, so every
   -- time before 1970 came out one second late (-86400 was 0:00:01), and the
   -- second before 1970 itself was taken for an error, because -1 is also
   -- what the C library answers when it cannot convert. On Windows the C
   -- runtime converts no year before 1970 at all, and such dates were left
   -- as they were with "invalid date" in the result.
   local tSeconds, tDate, tBack
   repeat for each item tSeconds in "-1,-2,-59,-60,-3600,-86399,-86400,-86401,-100000000,-315619200,-2208988800,0,1,86400,951782400,2147483648"
      put tSeconds into tDate
      convert tDate from seconds to dateItems
      TestAssert "seconds" && tSeconds && "make a date (" & tDate & ")", \
            the number of items of tDate is 7 and the result is empty
      put tDate into tBack
      convert tBack from dateItems to seconds
      TestAssert "seconds" && tSeconds && "come back from their date (" & tBack & ")", tBack is tSeconds
   end repeat

   -- No zone in use in 1969 is a part of a minute from universal time, so
   -- the seconds of these are the same everywhere.
   put -86400 into tDate
   convert tDate from seconds to dateItems
   TestAssert "a day before 1970 has no second over (" & tDate & ")", item 6 of tDate is 0
   put -1 into tDate
   convert tDate from seconds to dateItems
   TestAssert "the second before 1970 is :59 of 1969 (" & tDate & ")", \
         item 6 of tDate is 59 and item 1 of tDate is among the items of "1969,1970"
   put -2 into tDate
   convert tDate from seconds to dateItems
   TestAssert "two seconds before 1970 is :58 (" & tDate & ")", item 6 of tDate is 58

   -- Parts of a second go to the nearest second on both sides of 1970.
   put -0.6 into tDate
   convert tDate from seconds to dateItems
   TestAssert "seconds -0.6 is the second before 1970 (" & tDate & ")", item 6 of tDate is 59
   put 0.6 into tDate
   convert tDate from seconds to dateItems
   -- (macOS has always gone down to the whole second, the others to the
   -- nearest one, and each stays as it was)
   if the platform is "macos" then
      TestAssert "seconds 0.6 is second 0 of 1970 on macOS (" & tDate & ")", item 6 of tDate is 0
   else
      TestAssert "seconds 0.6 is the second after 1970 (" & tDate & ")", item 6 of tDate is 1
   end if

   put "1/1/1960" into tDate
   convert tDate to dateItems
   TestAssert "a date in 1960 converts (" & tDate & ")", item 1 to 3 of tDate is "1960,1,1"
   TestAssert "a date in 1960 is a date", "1/1/1960" is a date
end TestSecondsBeforeNineteenSeventyConvert

on TestHomeFolderOfANamedUserWithMoreAfterIt
   -- On Linux "~name/folder" looked up a user called "name/", so a path
   -- into another user's home folder never resolved, while "~name" alone
   -- did. Every Unix has a root user.
   if the platform is "Win32" then
      TestSkip "home folder of a named user", "no ~name paths on Windows"
      exit TestHomeFolderOfANamedUserWithMoreAfterIt
   end if
   TestAssert "~root is a folder", there is a folder "~root"
   TestAssert "~root/ is the same folder", there is a folder "~root/"
   TestAssert "a user that does not exist has no folder", \
         there is not a folder "~no-such-user-here/"
end TestHomeFolderOfANamedUserWithMoreAfterIt

on TestSecondsNoCalendarReachesDoNotCrash
   -- On Linux a count of seconds too large for any year (1e30) became an
   -- integer with no defined value, the C library answered that it has no
   -- such date, and the engine read the date it had not been given: a crash.
   local tSeconds, tDate
   repeat for each item tSeconds in "1e30,-1e30,1e18,-1e18,9e99"
      put tSeconds into tDate
      convert tDate from seconds to dateItems
      put tSeconds into tDate
      convert tDate from seconds to long date and long time
      put tSeconds into tDate
      convert tDate from seconds to internet date
      TestAssert "seconds" && tSeconds && "do not crash the engine", true
   end repeat
end TestSecondsNoCalendarReachesDoNotCrash

-- Deleting the default stack with no stack window open (an engine run with
-- -ui, a standalone that has closed its windows) left the default stack
-- empty or pointing at the deleted stack, and the next use of it read
-- memory that was gone: signal 11 on 7.4.5. The home stack is the default
-- then. Here a stack is open (the test runner's), so the case itself runs
-- in an engine of its own: _defaultstackdeleted.livecodescript.
on TestDeletingTheDefaultStackLeavesADefaultStack
   local tWas
   put the defaultStack into tWas
   create stack "CarriedDefaultA"
   set the defaultStack to "CarriedDefaultA"
   delete stack "CarriedDefaultA"
   TestAssert "there is a default stack after the default stack is deleted", the defaultStack is not empty
   TestAssert "it is not the deleted stack", "CarriedDefaultA" is not in the defaultStack
   create stack "CarriedDefaultB"
   TestAssert "a stack can be created then", there is a stack "CarriedDefaultB"
   delete stack "CarriedDefaultB"
   set the defaultStack to tWas
   TestAssert "the default stack can be set back", the defaultStack is tWas
end TestDeletingTheDefaultStackLeavesADefaultStack

on TestDeletingTheDefaultStackWithNoWindowOpen
   if the platform is "win32" or the environment is "server" or the environment is "mobile" then
      TestSkip "deleting the default stack with no window open", "the case runs a stack with -ui from a shell"
      exit TestDeletingTheDefaultStackWithNoWindowOpen
   end if
   local tEngine, tStack, tOutput, tStatus
   set the itemDelimiter to ":"
   -- (the address is <host>:<engine path>)
   put item 2 to -1 of the address into tEngine
   put the effective filename of me into tStack
   set the itemDelimiter to slash
   put "_defaultstackdeleted.livecodescript" into item -1 of tStack
   put shell(format("\"%s\" -ui \"%s\" 2>&1", tEngine, tStack)) into tOutput
   put the result into tStatus
   TestDiagnostic "status" && tStatus & ", output:" && tOutput
   TestAssert "the engine ends well (" & tStatus & ")", tStatus is empty or tStatus is 0
   TestAssert "the home stack is the default after the delete", \
         tOutput contains "after delete: stack " & quote & "_defaultStackDeleted" & quote
   TestAssert "a stack can be created and made the default then", \
         tOutput contains "now: stack " & quote & "DefaultB" & quote
end TestDeletingTheDefaultStackWithNoWindowOpen

-- Each run of styled text keeps its own font, size and style through a
-- save: the saved file names fonts by their place in a table, and the
-- lookup compared more bytes than an entry has.
on TestStyledRunsKeepTheirFontsThroughASave
   local tFile, tFonts, tRun, tStack
   put specialFolderPath("temporary") & "/oxtb7-font-table-" & the milliseconds & ".livecode" into tFile
   create stack "FontTableSaved"
   put the long id of stack "FontTableSaved" into tStack
   set the defaultStack to "FontTableSaved"
   create field "Styled"
   put "one two three four five six" into field "Styled"
   put "Courier,12,bold" & return & "Helvetica,18,italic" & return & "Times,9,plain" & return & \
         "Courier,14,plain" & return & "Helvetica,18,bold" & return & "Times,24,italic" into tFonts
   repeat with tRun = 1 to 6
      set the textFont of word tRun of field "Styled" to item 1 of line tRun of tFonts
      set the textSize of word tRun of field "Styled" to item 2 of line tRun of tFonts
      set the textStyle of word tRun of field "Styled" to item 3 of line tRun of tFonts
   end repeat
   save stack "FontTableSaved" as tFile
   TestAssert "the stack is saved (" & the result & ")", there is a file tFile
   delete stack "FontTableSaved"
   set the defaultStack to the short name of stack tFile
   repeat with tRun = 1 to 6
      TestAssert "word" && tRun && "keeps" && line tRun of tFonts, \
            the textFont of word tRun of field "Styled" & comma & the textSize of word tRun of field "Styled" & comma & \
            the textStyle of word tRun of field "Styled" is line tRun of tFonts
   end repeat
   delete stack "FontTableSaved"
   delete file tFile
end TestStyledRunsKeepTheirFontsThroughASave

-- A stack with many custom property sets, one of the last with an array in
-- it, saved in a format before 7.0, opens again. The names of the sets are
-- after the object's own block in the file, and 7.4.5 refused the file as
-- corrupted when there were more sets than bytes left in that block.
on TestManyPropertySetsWithAnArrayOpenFromAnOldFormat
   local tFile, tSet, tArray, tVersion
   put specialFolderPath("temporary") & "/oxtb7-many-sets-" & the milliseconds & ".rev" into tFile
   create stack "ManySets"
   -- (each set goes before the others as it is set: "s1" ends up last)
   put "kept" into tArray["key"]
   set the customPropertySet of stack "ManySets" to "s1"
   set the uValue of stack "ManySets" to tArray
   repeat with tSet = 2 to 300
      set the customPropertySet of stack "ManySets" to "s" & tSet
      set the uValue of stack "ManySets" to tSet
   end repeat
   set the customPropertySet of stack "ManySets" to empty
   put the stackFileVersion into tVersion
   set the stackFileVersion to "5.5"
   save stack "ManySets" as tFile
   TestAssert "the stack is saved (" & the result & ")", there is a file tFile
   set the stackFileVersion to tVersion
   delete stack "ManySets"
   TestAssert "the stack opens", there is a stack tFile
   TestAssert "with every set", the number of lines of the customPropertySets of stack tFile is 300
   put the customProperties["s1"] of stack tFile into tArray
   TestAssert "the array of the last set is kept", tArray["uValue"]["key"] is "kept"
   put the customProperties["s300"] of stack tFile into tArray
   TestAssert "the value of the first set is kept", tArray["uValue"] is 300
   delete stack "ManySets"
   delete file tFile
end TestManyPropertySetsWithAnArrayOpenFromAnOldFormat

-- A stack file whose styled run is longer than the paragraph's text (the
-- text made shorter by hand, the runs left as they were: the About box's
-- own file was so) opens with its runs kept inside the text. 7.4.5 read
-- past the end of the string: the htmlText here was 967 characters of
-- whatever lay after it, and laying such a field out could crash or hang.
on TestAStyledRunPastItsTextIsKeptInside
   local tFile, tData, tOld, tText, tAt, tHtml, tWas
   put the defaultStack into tWas
   put specialFolderPath("temporary") & "/oxtb7-run-past-text-" & the milliseconds & ".livecode" into tFile
   repeat 12
      put "abcdefghi " after tText
   end repeat
   create stack "RunPastText"
   set the defaultStack to "RunPastText"
   create field "Styled"
   put tText into field "Styled"
   set the textStyle of char 1 to 50 of field "Styled" to "bold"
   set the textStyle of char 81 to 120 of field "Styled" to "italic"
   save stack "RunPastText" as tFile
   delete stack "RunPastText"
   set the defaultStack to tWas

   -- the text as the file holds it: its length in a byte, then its bytes.
   -- Two characters are put where the hundred and twenty were, and the
   -- three runs (50, 30 and 40 characters) are left as they are.
   put URL ("binfile:" & tFile) into tData
   put numToByte(120) & tText into tOld
   put byteOffset(tOld, tData) into tAt
   TestAssert "the saved file holds the text", tAt > 0
   if tAt is 0 then
      delete file tFile
      exit TestAStyledRunPastItsTextIsKeptInside
   end if
   put numToByte(2) & "ab" into byte tAt to tAt + 120 of tData
   put tData into URL ("binfile:" & tFile)

   lock messages
   go invisible stack tFile
   unlock messages
   TestAssert "the changed file opens", there is a stack "RunPastText"
   TestAssert "its text is the two characters", the text of field "Styled" of stack "RunPastText" is "ab"
   put the htmlText of field "Styled" of stack "RunPastText" into tHtml
   TestAssert "its htmlText is those two, in the first run's style (" & the number of chars in tHtml && "characters)", \
         tHtml is "<p><b>ab</b></p>"
   TestAssert "the two are bold, not the last run's italic", \
         the textStyle of char 1 to 2 of field "Styled" of stack "RunPastText" is "bold"
   TestAssert "the field's lines can be measured", the formattedHeight of field "Styled" of stack "RunPastText" > 0
   delete stack "RunPastText"
   delete file tFile
end TestAStyledRunPastItsTextIsKeptInside

-- export as GIF gives the same bytes each time. With giflib 5.0 the
-- version in the file's first six bytes (GIF87a or GIF89a) came from memory
-- that was never set, so two runs of one export could differ in it (seen:
-- one run in three wrote GIF89a for a picture the others wrote as GIF87a).
-- A picture with nothing GIF89a added is GIF87a, every time.
on TestExportAsGifGivesTheSameBytesEachTime
   local tWas, tFirst, tNext, tSame, tI, tBack
   put the defaultStack into tWas
   create invisible stack "GifExportStack"
   set the defaultStack to "GifExportStack"
   create image "small"
   set the rect of image "small" to 0,0,5,3
   -- (three colours: a table of four is written, one entry not the picture's)
   set the imageData of image "small" to \
         numToByte(0) & numToByte(255) & numToByte(0) & numToByte(0) & \
         numToByte(0) & numToByte(0) & numToByte(255) & numToByte(0) & \
         numToByte(0) & numToByte(0) & numToByte(0) & numToByte(255) & \
         numToByte(0) & numToByte(255) & numToByte(0) & numToByte(0) & \
         numToByte(0) & numToByte(0) & numToByte(255) & numToByte(0) & \
         numToByte(0) & numToByte(0) & numToByte(0) & numToByte(255) & \
         numToByte(0) & numToByte(255) & numToByte(0) & numToByte(0) & \
         numToByte(0) & numToByte(0) & numToByte(255) & numToByte(0) & \
         numToByte(0) & numToByte(0) & numToByte(0) & numToByte(255) & \
         numToByte(0) & numToByte(255) & numToByte(0) & numToByte(0) & \
         numToByte(0) & numToByte(0) & numToByte(255) & numToByte(0) & \
         numToByte(0) & numToByte(0) & numToByte(0) & numToByte(255) & \
         numToByte(0) & numToByte(255) & numToByte(0) & numToByte(0) & \
         numToByte(0) & numToByte(0) & numToByte(255) & numToByte(0) & \
         numToByte(0) & numToByte(0) & numToByte(0) & numToByte(255)
   export image "small" to tFirst as GIF
   put true into tSame
   repeat with tI = 1 to 40
      -- (memory is used and given back between the exports)
      get the properties of image "small"
      export image "small" to tNext as GIF
      if tNext is not tFirst then put false into tSame
   end repeat
   TestAssert "forty-one exports of one picture are the same bytes", tSame
   TestAssert "a plain picture is written as GIF87a", byte 1 to 6 of tFirst is "GIF87a"
   create image "back"
   set the text of image "back" to tFirst
   TestAssert "and read back it is the picture", the imageData of image "back" is the imageData of image "small"
   set the defaultStack to tWas
   delete stack "GifExportStack"
end TestExportAsGifGivesTheSameBytesEachTime
