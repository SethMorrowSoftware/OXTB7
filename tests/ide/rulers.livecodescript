script "oxtb7RulersTest"
-- View > Rulers. The horizontal ruler is 16 pixels tall, but its stack kept
-- the 32 every new stack starts with as its minHeight, and on Linux its
-- window came up 32 tall. The rulers library's front script fitted the
-- rulers again on every resizeStack, the ruler's own included: it asked
-- for 16 once more, the window came back 32, and View > Rulers froze the
-- IDE in that loop. revCalculateRulers now gives the ruler a minHeight no
-- taller than itself, and a ruler's own resizeStack no longer fits the
-- rulers again. A stack the rulers follow still moves them when it is
-- resized.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/rulers.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut, sBackLib, sRulersLib, sCalls

on startup
   try
      lock messages
      put $OXTB7_TOOLSET & "/libraries/revbackscriptlibrary.livecodescript" into sBackLib
      put $OXTB7_TOOLSET & "/libraries/revrulersscriptlibrary.livecodescript" into sRulersLib
      get the name of stack sBackLib
      get the name of stack sRulersLib
      get the name of stack ($OXTB7_TOOLSET & "/libraries/revcommonlibrary.livecodescript")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revrulersh.rev")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revrulersv.rev")
      create invisible stack "revPreferences"
      set the cREVRulerMeasurement of stack "revPreferences" to "pixels"
      unlock messages
      insert the script of stack "revCommonLibrary" into back
      insert the script of me into back
      openTheRulers
      checkTheHeight
      checkTheRulersOwnResize
      checkTheStacksResize
      checkNoLoop
      closeTheRulers
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check

-- What View > Rulers does (revMenubar's "Rulers" case) over a stack being
-- edited
command openTheRulers
   create stack "OxtbRulerTop"
   set the rect of stack "OxtbRulerTop" to 300,200,700,500
   go stack "OxtbRulerTop"
   wait 200 milliseconds with messages
   lock messages
   dispatch "revCalculateRulers" to stack sBackLib
   if the mode of the topStack is 1 then
      palette "revRulersH"
      palette "revRulersV"
   end if
   unlock messages
   wait 500 milliseconds with messages
end openTheRulers

command closeTheRulers
   send "revUnloadLibrary" to stack sRulersLib
   lock messages
   close stack "revRulersH"
   close stack "revRulersV"
   unlock messages
end closeTheRulers

-- The library's front script fits the rulers by revPartCalculateRulers, a
-- back script's: counted here, then run as the IDE runs it
on revPartCalculateRulers
   add 1 to sCalls
   dispatch "revPartCalculateRulers" to stack sBackLib
end revPartCalculateRulers

on revInternal__LoadLibrary pName
   if pName is "revRulersScriptLibrary" then send "revLoadLibrary" to stack sRulersLib
end revInternal__LoadLibrary

-- revPartCalculateRulers (revbackscriptlibrary) makes a ruler 16 pixels
-- thick, and 2 fewer on a Mac
function rulerThickness
   if the platform is "MacOS" then return 14
   return 16
end rulerThickness

command checkTheHeight
   check "the horizontal ruler's minHeight is no taller than the ruler", the minHeight of stack "revRulersH" <= 14, true
   check "the horizontal ruler opens 16 pixels tall (14 on a Mac)", the height of stack "revRulersH", rulerThickness()
   check "the vertical ruler opens 16 pixels wide (14 on a Mac)", the width of stack "revRulersV", rulerThickness()
   check "the rulers are palettes", the mode of stack "revRulersH" & comma & the mode of stack "revRulersV", "4,4"
end checkTheHeight

-- A window manager may hand a ruler back a size other than the one asked
-- for: its resizeStack must not fit the rulers again
command checkTheRulersOwnResize
   put 0 into sCalls
   send "resizeStack 424,32,424,16" to card 1 of stack "revRulersH"
   check "a ruler's own resizeStack does not fit the rulers again", sCalls, 0
   put 0 into sCalls
   send "resizeStack 16,315,16,303" to card 1 of stack "revRulersV"
   check "the vertical ruler's own resizeStack does not either", sCalls, 0
end checkTheRulersOwnResize

command checkTheStacksResize
   put 0 into sCalls
   set the rect of stack "OxtbRulerTop" to 300,200,760,540
   wait 300 milliseconds with messages
   check "resizing the stack fits the rulers to it", sCalls > 0, true
   if the platform is "MacOS" then
      -- revPartCalculateRulers: 2 wider and 2 taller on a Mac
      check "the horizontal ruler follows the stack's width", the width of stack "revRulersH", 460 + 26
      check "the vertical ruler follows the stack's height", the height of stack "revRulersV", 340 + 5
   else
      check "the horizontal ruler follows the stack's width", the width of stack "revRulersH", 460 + 24
      check "the vertical ruler follows the stack's height", the height of stack "revRulersV", 340 + 3
   end if
   check "the horizontal ruler stays as tall", the height of stack "revRulersH", rulerThickness()
end checkTheStacksResize

-- Left alone, the rulers settle
command checkNoLoop
   put 0 into sCalls
   wait 1 second with messages
   check "the rulers settle when left alone", sCalls <= 2, true
end checkNoLoop
