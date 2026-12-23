script "oxtb7BrowserDarkIconsTest"
-- The Application Browser's list draws a picture before each line (a
-- stack's, a substack's, the clips', the triangles that open a line):
-- revIcons' images, dark greys drawn for a light list, named in the
-- list's htmlText by their ids. On the dark list of a dark IDE they could
-- hardly be seen. While the IDE is dark the browser has a light copy of
-- each with the same id (oxtbBrowserDarkIcons in
-- revfrontscriptlibrary.livecodescript), which the engine finds in the
-- field's own stack before revIcons'; while it is light, none.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/browser-dark-icons.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut, kIcons

on startup
   try
      lock messages
      get the name of stack ($OXTB7_TOOLSET & "/libraries/revfrontscriptlibrary.livecodescript")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revicons.rev")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revapplicationoverview.rev")
      unlock messages
      checkTheBrowser
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

command checkTheBrowser
   local tIcon, tCopies, tLightBefore, tLightDark, tLightAfter
   check "the browser's stack is there", there is a stack "revApplicationOverview", true
   dispatch function "oxtbBrowserIcons" to stack "revfrontscriptlibrary" with "revApplicationOverview"
   put the result into kIcons
   check "the browser names its pictures, the main stack's among them (" & kIcons & ")", \
         "200083" is among the items of kIcons and the number of items of kIcons >= 6, true
   repeat for each item tIcon in kIcons
      check "revIcons has image" && tIcon, there is an image id tIcon of stack "revIcons", true
   end repeat
   put lightOfTheStackIcon() into tLightBefore
   dispatch "oxtbBrowserDarkIcons" to stack "revfrontscriptlibrary" with the long id of stack "revApplicationOverview", true
   put 0 into tCopies
   repeat for each item tIcon in kIcons
      if there is an image id tIcon of stack "revApplicationOverview" then add 1 to tCopies
   end repeat
   check "dark: the browser has a copy of each picture", tCopies, the number of items of kIcons
   put lightOfTheStackIcon() into tLightDark
   check "dark: a list of the browser draws the stack's picture lighter (" & tLightBefore && "then" && tLightDark & ")", \
         tLightDark > tLightBefore, true
   dispatch "oxtbBrowserDarkIcons" to stack "revfrontscriptlibrary" with the long id of stack "revApplicationOverview", true
   put 0 into tCopies
   repeat with i = 1 to the number of images of stack "revApplicationOverview"
      if the id of image i of stack "revApplicationOverview" is among the items of kIcons then add 1 to tCopies
   end repeat
   check "dark, a second time: still one copy of each", tCopies, the number of items of kIcons
   dispatch "oxtbBrowserDarkIcons" to stack "revfrontscriptlibrary" with the long id of stack "revApplicationOverview", false
   put 0 into tCopies
   repeat for each item tIcon in kIcons
      if there is an image id tIcon of stack "revApplicationOverview" then add 1 to tCopies
   end repeat
   check "light: the copies are gone", tCopies, 0
   put lightOfTheStackIcon() into tLightAfter
   check "light: the picture is drawn as before", tLightAfter, tLightBefore
   check "light: no group is left for them", there is a group "oxtbDarkIcons" of stack "revApplicationOverview", false
   -- any other stack is left as it is
   lock messages
   create invisible stack "My Browser Look-alike"
   unlock messages
   dispatch "oxtbBrowserDarkIcons" to stack "revfrontscriptlibrary" with the long id of stack "My Browser Look-alike", true
   check "a user's stack gets no copies", the number of images of stack "My Browser Look-alike", 0
end checkTheBrowser

-- the summed lightness of a field of the browser's stack that draws the
-- main stack's picture, as the browser's list does, on black
function lightOfTheStackIcon
   local tDefault, tData, tSum, tField
   put the defaultStack into tDefault
   lock messages
   set the defaultStack to "revApplicationOverview"
   create field "oxtb7IconProbe"
   put it into tField
   set the rect of tField to 0, 0, 40, 30
   set the opaque of tField to true
   set the backColor of tField to "0,0,0"
   set the showBorder of tField to false
   set the htmlText of tField to "<p><img src=" & quote & "200083" & quote & "></p>"
   create image "oxtb7IconShot"
   export snapshot from tField to image "oxtb7IconShot" as PNG
   put the imageData of image "oxtb7IconShot" into tData
   put 0 into tSum
   repeat with i = 1 to the number of bytes of tData - 3 step 4
      add byteToNum(byte i + 1 of tData) + byteToNum(byte i + 2 of tData) + byteToNum(byte i + 3 of tData) to tSum
   end repeat
   delete image "oxtb7IconShot"
   delete tField
   set the defaultStack to tDefault
   unlock messages
   return tSum
end lightOfTheStackIcon

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check
