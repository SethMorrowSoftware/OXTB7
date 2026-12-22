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
   TestAssert "%hd of 3000000000", format("%hd", 3000000000) is "0"
   TestAssert "%c of 65", format("%c", 65) is "A"
end TestFormatOfWholeNumbersPast32Bits
