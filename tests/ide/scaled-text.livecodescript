script "oxtb7ScaledTextTest"
-- Linux text drawn larger than its stack's pixels: in a window on a
-- screen whose density is not 96 dpi (Linux's pixelScale is its dpi / 96),
-- at Preferences > Appearance > Interface size, in a stack whose
-- scaleFactor is not 1, and in a snapshot taken at a size. Pango's FT2
-- renderer drew a line laid out under a matrix that scales with each
-- glyph larger than its place in the line, so the words ran together, and
-- with the line moved down by the scale, so its bottom was cut off ("Hxg
-- File Inspector" at twice its size: its first letter 5 pixels low and
-- wider, the g's tail gone). libgraphics/src/lnxtext.cpp lays such a
-- line out in the screen's pixels now, in a font of the size times the
-- scale. A snapshot at a size is drawn through the same code as a window
-- at a scale, with no display, so a field's words are snapshotted at 1:1
-- and at 2 and 3 times their size, and the ink of the larger ones must be
-- the ink at 1:1 scaled, to a pixel or two a times (hinting differs a
-- little from size to size). At 1:1 the words are drawn as before.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/scaled-text.livecodescript
--
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE
--
-- On Windows and macOS, which draw their text through their own systems'
-- code, there is nothing to check: one PASS line says so.

local sOut

on startup
   try
      if the platform is "Linux" then
         checkScaledText
      else
         put "PASS not Linux: nothing to check" & return after sOut
      end if
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

command checkScaledText
   local tBox, tScaled, tWant, tSlack
   if "DejaVu Sans" is not among the lines of the fontNames then
      put "PASS DejaVu Sans is not installed: scaled text is not measured" & return after sOut
      exit checkScaledText
   end if
   create invisible stack "oxtb7ScaledText"
   set the defaultStack to "oxtb7ScaledText"
   set the rect of stack "oxtb7ScaledText" to 100, 100, 500, 200
   create field "Words"
   set the dontWrap of field "Words" to true
   set the showBorder of field "Words" to false
   set the opaque of field "Words" to true
   set the backColor of field "Words" to "white"
   set the foreColor of field "Words" to "black"
   set the textFont of field "Words" to "DejaVu Sans"
   set the textSize of field "Words" to 12
   set the margins of field "Words" to 4
   set the rect of field "Words" to 10, 10, 210, 40
   put "Hxg File Inspector" into field "Words"
   create image "Picture"
   put inkBox(1) into tBox
   check "the words have ink at 1:1", the number of items of tBox, 4
   if the number of items of tBox is not 4 then exit checkScaledText
   repeat for each item tScale in "2,3"
      put inkBox(tScale) into tScaled
      -- the 1:1 ink's edges, scaled: left and top at their pixel's start,
      -- right and bottom at their pixel's end
      put round(item 1 of tBox * tScale), round(item 2 of tBox * tScale), \
            round((item 3 of tBox + 1) * tScale) - 1, round((item 4 of tBox + 1) * tScale) - 1 into tWant
      put tScale into tSlack
      check "at" && tScale && "times, the words' ink is the 1:1 ink scaled (got" && tScaled & ", wanted" && tWant && "to" && tSlack && "pixels)", \
            near(tScaled, tWant, tSlack), true
   end repeat
end checkScaledText

-- The ink of field "Words" snapshotted at pScale times its size:
-- left,top,right,bottom of its pixels that are darker than mid grey, in
-- the snapshot's pixels; empty if none
function inkBox pScale
   local tWidth, tHeight, tData, tLeft, tTop, tRight, tBottom, tRow
   put the width of field "Words" * pScale into tWidth
   put the height of field "Words" * pScale into tHeight
   if pScale is 1 then
      export snapshot from field "Words" to image "Picture" as PNG
   else
      export snapshot from field "Words" at size tWidth, tHeight to image "Picture" as PNG
   end if
   put the width of image "Picture" into tWidth
   put the height of image "Picture" into tHeight
   put the imageData of image "Picture" into tData
   put tWidth into tLeft
   put tHeight into tTop
   put -1 into tRight
   put -1 into tBottom
   repeat with y = 0 to tHeight - 1
      put y * tWidth * 4 into tRow
      repeat with x = 0 to tWidth - 1
         -- (each pixel: a pad byte, then red, green and blue)
         if byteToNum(byte (tRow + x * 4 + 2) of tData) < 128 then
            if x < tLeft then put x into tLeft
            if x > tRight then put x into tRight
            if y < tTop then put y into tTop
            if y > tBottom then put y into tBottom
         end if
      end repeat
   end repeat
   if tRight < 0 then return empty
   return tLeft, tTop, tRight, tBottom
end inkBox

-- whether each item of pGot is within pSlack of pWanted's
function near pGot, pWanted, pSlack
   if the number of items of pGot is not the number of items of pWanted then return false
   repeat with i = 1 to the number of items of pWanted
      if abs(item i of pGot - item i of pWanted) > pSlack then return false
   end repeat
   return true
end near

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check
