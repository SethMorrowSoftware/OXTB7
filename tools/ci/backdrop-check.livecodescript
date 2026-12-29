script "oxtb7BackdropCheck"
/*
Copyright (C) 2026 OXTB7 contributors.

This file is part of OXTB7.

OXTB7 is free software; you can redistribute it and/or modify it under
the terms of the GNU General Public License v3 as published by the Free
Software Foundation.

OXTB7 is distributed in the hope that it will be useful, but WITHOUT ANY
WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
FOR A PARTICULAR PURPOSE.  See the GNU General Public License for more
details.

You should have received a copy of the GNU General Public License
along with OXTB7.  If not see <http://www.gnu.org/licenses/>.  */

-- The windows for tools/ci/backdrop_check.py (see there), which runs
--
--    <standalone engine> tools/ci/backdrop-check.livecodescript
--
-- on Linux under Xvfb. It opens a stack and a palette, writes their windows
-- to $OXT_BDC_DIR/log.txt ("WINDOWS <stack> <palette>"), then does what the
-- file $OXT_BDC_DIR/do says ("set", "another colour", "taken away",
-- "set again", "quit") and removes that file when it is done.

local sDir

on startup
   put $OXT_BDC_DIR into sDir
   try
      bdcStack "OXTBackdropStack"
      go stack "OXTBackdropStack"
      bdcStack "OXTBackdropPalette"
      palette stack "OXTBackdropPalette"
      wait 300 milliseconds with messages
      put "WINDOWS" && the windowID of stack "OXTBackdropStack" && \
            the windowID of stack "OXTBackdropPalette" & return into URL ("binfile:" & sDir & "/log.txt")
   catch tError
      put "ERROR" && line 1 of tError & return into URL ("binfile:" & sDir & "/log.txt")
      quit
   end try
   send "bdcPoll" to me in 50 milliseconds
end startup

command bdcStack pName
   create invisible stack pName
   set the rect of stack pName to 100,100,500,400
   set the visible of stack pName to true
end bdcStack

on bdcPoll
   local tDo
   if there is a file (sDir & "/do") then
      put word 1 to -1 of URL ("file:" & sDir & "/do") into tDo
      switch tDo
         case "quit"
            quit
            break
         case "another colour"
            set the backdrop to "0,100,0"
            break
         case "taken away"
            set the backdrop to none
            break
         default
            set the backdrop to "139,0,0"
      end switch
      delete file (sDir & "/do")
   end if
   send "bdcPoll" to me in 50 milliseconds
end bdcPoll
