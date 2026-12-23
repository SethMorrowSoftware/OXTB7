script "oxtb7ScaleTicksTest"
-- A scale (a slider) that shows its value draws tick marks, as many as
-- its length divided by (pageInc - lineInc). The revSmartSave plugin's has
-- a pageInc that is its lineInc: on an Apple Silicon Mac the number of
-- marks came to 65535, and drawing them stopped the IDE for minutes
-- (engine/src/osxtheme.cpp makes the number as an Intel Mac did: none).
-- The scale is drawn here, in each look; a run that does not finish is
-- the failure.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/scale-ticks.livecodescript
--
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut

on startup
   try
      checkTheScale
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

command checkTheScale
   local tIncs, tStarted
   create invisible stack "oxtb7ScaleTicks"
   set the defaultStack to "oxtb7ScaleTicks"
   set the rect of stack "oxtb7ScaleTicks" to 100, 100, 400, 400
   create image "Picture"
   create scrollbar "Scale"
   set the style of scrollbar "Scale" to "scale"
   set the rect of scrollbar "Scale" to 20, 20, 164, 166
   set the startValue of scrollbar "Scale" to 1
   set the endValue of scrollbar "Scale" to 9
   set the showValue of scrollbar "Scale" to true
   -- the plugin's own, then a pageInc under the lineInc, then a usual one
   repeat for each line tIncs in "1.999786,1.999786" & return & "1,0.5" & return & "1,3"
      set the lineInc of scrollbar "Scale" to item 1 of tIncs
      set the pageInc of scrollbar "Scale" to item 2 of tIncs
      put the milliseconds into tStarted
      export snapshot from scrollbar "Scale" to image "Picture" as PNG
      check "a scale with lineInc and pageInc" && tIncs && "is drawn", the width of image "Picture" > 0, true
      check "and in under 5 seconds", the milliseconds - tStarted < 5000, true
   end repeat
   check "the plugin's scale has those: a pageInc that is its lineInc", pluginIncsAreEqual(), true
   delete stack "oxtb7ScaleTicks"
end checkTheScale

-- whether the revSmartSave plugin's scale still has the pageInc and
-- lineInc that made the marks numberless (the case the test is for)
function pluginIncsAreEqual
   local tFile, tSame
   set the itemDelimiter to slash
   put item 1 to -2 of $OXTB7_TOOLSET & "/Plugins/revSmartSave 1.1.rev" into tFile
   if there is not a file tFile then return true
   lock messages
   put the pageInc of scrollbar "TimerScroll" of stack tFile is the lineInc of scrollbar "TimerScroll" of stack tFile into tSame
   delete stack "revSmartSave"
   unlock messages
   return tSame
end pluginIncsAreEqual

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check
