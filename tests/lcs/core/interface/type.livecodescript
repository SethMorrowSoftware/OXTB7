script "CoreInterfaceType"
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

-- "type" sends a key for each character. An emoji takes two code units in the
-- text, and it was two keys: its own, and one that nobody typed.
on TestTypeEmoji
   local tKeys

   create invisible stack "typeTest"
   set the defaultStack to "typeTest"
   create field "typed"
   set the traversalOn of field "typed" to true
   set the script of field "typed" to "on rawKeyDown pKey" & return & "set the uKeys of me to the uKeys of me & pKey & comma" & return & "pass rawKeyDown" & return & "end rawKeyDown"

   select text of field "typed"
   type "ab"
   put the uKeys of field "typed" into tKeys
   TestAssert "two letters are two keys", tKeys is "97,98,"
   TestAssert "and they are typed", the text of field "typed" is "ab"

   set the uKeys of field "typed" to empty
   select text of field "typed"
   type numToCodepoint(128512) & "ab" & numToCodepoint(127881)
   put the uKeys of field "typed" into tKeys
   TestAssert "an emoji is one key", the number of items of tKeys is 4
   TestAssert "and the next key is the letter behind it", item 2 to 3 of tKeys is "97,98"

   delete stack "typeTest"
end TestTypeEmoji
