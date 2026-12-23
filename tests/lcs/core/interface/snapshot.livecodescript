script "CoreInterfaceSnapshot"
-- OXTB7: pictures taken of a card and of its controls, with no window on
-- the screen (the engine draws them itself). The IDE and the screenshot
-- tour take these all the time, and a crash was seen on Windows in 7.4.5
-- taking one from a rect; no test took any. Each form gives a picture of
-- the size asked for, and odd rects (empty, outside the card, larger than
-- it) give an error or a picture, never a crash.

local sStack

private command makeTheStack
   create invisible stack "OxtbSnapshotTest"
   put the long id of stack "OxtbSnapshotTest" into sStack
   set the defaultStack to "OxtbSnapshotTest"
   set the rect of sStack to 100, 100, 400, 300
   set the backColor of sStack to "255,255,255"
   create button "Push"
   set the rect of button "Push" to 20, 20, 140, 50
   create field "Words"
   set the rect of field "Words" to 20, 70, 220, 150
   put "The quick brown fox" into field "Words"
   create graphic "Box"
   set the style of graphic "Box" to "rectangle"
   set the opaque of graphic "Box" to true
   set the backColor of graphic "Box" to "200,30,30"
   set the rect of graphic "Box" to 230, 20, 280, 70
   create image "Picture"
end makeTheStack

private function pictureSize pData
   set the text of image "Picture" of sStack to pData
   return the width of image "Picture" of sStack, the height of image "Picture" of sStack
end pictureSize

on TestSnapshotOfAControl
   makeTheStack
   local tData
   export snapshot from button "Push" to tData as PNG
   TestAssert "a button's picture is a PNG", byte 2 to 4 of tData is "PNG"
   TestAssert "of the button's size", pictureSize(tData) is "120,30"
   export snapshot from graphic "Box" to tData as PNG
   TestAssert "a graphic's picture is of its size", pictureSize(tData) is "50,50"
   export snapshot from field "Words" to tData as JPEG
   TestAssert "a field's picture as JPEG is data", the number of bytes of tData > 100
   import snapshot from button "Push"
   TestAssert "import snapshot of a control makes an image of its size", \
         the width of last image is 120 and the height of last image is 30
   delete last image
end TestSnapshotOfAControl

on TestSnapshotOfACard
   makeTheStack
   local tData
   export snapshot from this card of sStack to tData as PNG
   TestAssert "a card's picture is of the card's size", pictureSize(tData) is "300,200"
end TestSnapshotOfACard

on TestSnapshotFromRectOfACard
   makeTheStack
   local tData, tCard
   put the long id of this card of sStack into tCard
   export snapshot from rect "230,20,280,70" of tCard to tData as PNG
   TestAssert "a rect of a card gives a picture of the rect's size", pictureSize(tData) is "50,50"
   set the text of image "Picture" to tData
   TestAssert "and it is of what is drawn there (the red box)", \
         byteToNum(byte (25 * 50 + 25) * 4 + 2 of the imageData of image "Picture") > 150 \
         and byteToNum(byte (25 * 50 + 25) * 4 + 3 of the imageData of image "Picture") < 100
   export snapshot from rect (the rect of button "Push") of tCard to image "Picture" as PNG
   TestAssert "a rect of a card to an image sets the image", the width of image "Picture" is 120
   export snapshot from rect "0,0,300,200" of tCard to tData as PNG
   TestAssert "the whole card as a rect", pictureSize(tData) is "300,200"
   export snapshot from rect "20,20,80,50" of button "Push" to tData as PNG
   TestAssert "a rect of a control gives a picture", byte 2 to 4 of tData is "PNG"
   export snapshot from rect "20,20,140,50" of tCard at size 240,60 to tData as PNG
   TestAssert "at a size, the picture is that size", pictureSize(tData) is "240,60"
end TestSnapshotFromRectOfACard

-- Rects that hold nothing, or more than the card: an error or a picture
on TestSnapshotFromOddRects
   makeTheStack
   local tData, tCard, tError, tCount
   put the long id of this card of sStack into tCard
   put 0 into tCount
   repeat for each line tRect in "250,150,400,300" & return & "-50,-50,50,50" & return & "0,0,2000,1500" \
         & return & "500,500,600,600" & return & "10,10,10,10" & return & "50,50,20,20" & return & "0,0,1,1"
      put empty into tData
      put empty into tError
      try
         export snapshot from rect tRect of tCard to tData as PNG
      catch tError
      end try
      add 1 to tCount
      TestAssert "rect" && tRect && "gives a picture or an error", \
            tError is not empty or tData is empty or byte 2 to 4 of tData is "PNG"
   end repeat
   TestAssert "every odd rect was tried", tCount is 7
end TestSnapshotFromOddRects

-- A stack that was never opened, and one that is closed
on TestSnapshotOfAStackThatIsNotOpen
   makeTheStack
   local tData
   close sStack
   export snapshot from button "Push" of sStack to tData as PNG
   TestAssert "a control of a closed stack is pictured", byte 2 to 4 of tData is "PNG"
   export snapshot from rect "0,0,100,100" of card 1 of sStack to tData as PNG
   TestAssert "and a rect of its card", byte 2 to 4 of tData is "PNG"
end TestSnapshotOfAStackThatIsNotOpen
