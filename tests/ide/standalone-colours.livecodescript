script "oxtb7StandaloneColoursTest"
-- A standalone keeps its stack's own colours, and its uncoloured words
-- stand out from the light background its stack paints, on a light and
-- on a dark desktop.
--
-- OXT Lite 7's standalone engine set the stack's foregroundColor and
-- backgroundColor before preOpenStack, whatever the stack had set (black
-- words and no background on a light desktop, white words on a dark one),
-- so a stack lost its own colours as a standalone; LiveCode 7.1.4 set
-- none. And on a dark desktop a white card's words were white on white.
-- engine/src/mode_standalone.cpp (MCStandaloneApplyAppearance) and
-- engine/src/object.cpp (MCObjectGetDarkTextColor) say how OXTB7 draws
-- them now.
--
-- A button's words are on the face the theme draws, not on the stack's
-- background: on a dark desktop a dark GTK theme draws a standard
-- button's face and an option menu's dark, so black words a stack sets
-- for its light background were black on dark grey there. They take the
-- theme's light words on those faces now; the stack's colours, as its
-- scripts read them, are as it set them, and a light desktop draws them
-- black as before.
--
-- A button the theme draws no face for (a flat rectangle) is filled with
-- the colour it inherits, so its uncoloured words are on that: a white
-- stack's flat button showed white words on white on a dark desktop, as
-- a white card's did. They are black on it now.
--
-- Five stacks are built into Linux standalones with the package's own
-- standalone engine (Runtime/Linux/<processor>/Standalone): one red with
-- yellow words, one white whose words have no colour, one white with a
-- flat button whose words have no colour, and two light ones whose words
-- are black, with a standard button and with an option menu.
-- Each is started
-- under xvfb-run on a light desktop, then on a dark one (the dark GTK 2
-- theme of tools/ci/ide_smoke.py, which the engine draws with and asks
-- first, and a gsettings first on the PATH that says the desktop prefers
-- dark), and writes the colours it sees and
-- how far, in lightness, its field's or button's words are from what
-- they are drawn on in a picture of its card.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/standalone-colours.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut, sFolder, sPath

on startup
   put $PATH into sPath
   try
      if the platform is not "Linux" then
         put "PASS skipped: a Linux standalone is started only on Linux" & return after sOut
      else if word 1 to -1 of shell("command -v xvfb-run") is empty then
         put "PASS skipped: no xvfb-run to start the standalone under" & return after sOut
      else
         checkTheStandalones
      end if
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put sPath into $PATH
   if sFolder is not empty then get shell("rm -rf" && quote & sFolder & quote)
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

command checkTheStandalones
   local tEngine, tReport, tLook, tKind
   put specialFolderPath("temporary") & "/oxtb7-standalone-colours-" & the milliseconds into sFolder
   create folder sFolder
   put standaloneEngine() into tEngine
   check "the package has a Linux standalone engine", there is a file tEngine, true
   if there is not a file tEngine then exit checkTheStandalones
   buildStandalone "OxtbRed", "200,30,30", "255,255,0", tEngine, "field"
   buildStandalone "OxtbWhite", "255,255,255", empty, tEngine, "field"
   buildStandalone "OxtbButton", "251,249,244", "0,0,0", tEngine, "button"
   buildStandalone "OxtbMenu", "251,249,244", "0,0,0", tEngine, "menu"
   buildStandalone "OxtbFlat", "255,255,255", empty, tEngine, "flat"
   repeat for each item tLook in "light,dark"
      put runStandalone("OxtbRed", tLook) into tReport
      check "the red stack, on a" && tLook && "desktop, says so", line 3 of tReport, tLook
      check "the red stack keeps its background on a" && tLook && "desktop", line 1 of tReport, "200,30,30"
      check "the red stack keeps its words' colour on a" && tLook && "desktop", line 2 of tReport, "255,255,0"
      check "the red stack's words stand out on a" && tLook && "desktop", line 4 of tReport > 90, true
      put runStandalone("OxtbWhite", tLook) into tReport
      check "the white stack keeps its background on a" && tLook && "desktop", line 1 of tReport, "255,255,255"
      check "the white stack's words have no colour on a" && tLook && "desktop", line 2 of tReport, empty
      check "the white stack's words stand out on a" && tLook && "desktop (" & line 4 of tReport & ")", line 4 of tReport > 90, true
      put runStandalone("OxtbFlat", tLook) into tReport
      check "the flat button's stack keeps its background on a" && tLook && "desktop", line 1 of tReport, "255,255,255"
      check "the flat button's words have no colour on a" && tLook && "desktop", line 2 of tReport, empty
      check "the flat button's words stand out from the white it is filled with on a" && tLook && "desktop (" & line 4 of tReport & ")", line 4 of tReport > 90, true
      repeat for each item tKind in "Button,Menu"
         put runStandalone("Oxtb" & tKind, tLook) into tReport
         check "the" && tKind && "stack keeps its background on a" && tLook && "desktop", line 1 of tReport, "251,249,244"
         check "the" && tKind && "stack keeps its black words, as its scripts read them, on a" && tLook && "desktop", line 2 of tReport, "0,0,0"
         check "and its" && tolower(tKind) && "inherits them, as before, on a" && tLook && "desktop", line 5 of tReport, "0,0,0"
         check "the" && tolower(tKind) & "'s words stand out from its face on a" && tLook && "desktop (" & line 4 of tReport & ")", line 4 of tReport > 90, true
      end repeat
   end repeat
end checkTheStandalones

-- the package's one Linux standalone engine
function standaloneEngine
   local tRuntime, tFolders
   set the itemDelimiter to "/"
   put item 1 to -2 of $OXTB7_TOOLSET & "/Runtime/Linux" into tRuntime
   set the defaultFolder to tRuntime
   put the folders into tFolders
   filter tFolders without ".*"
   return tRuntime & "/" & line 1 of tFolders & "/Standalone"
end standaloneEngine

-- A stack with pBack and pFore as its colours and, by pKind, a field, a
-- standard button, an option menu or an opaque flat button with no colour
-- of its own ("Words"),
-- built into a standalone in the test's folder. The standalone writes to
-- $OXTB7_APP_REPORT its stack's colours, the systemAppearance, how far
-- (of 255) the lightness farthest from the commonest is from it where
-- the words are, in a picture of its card, and the words' colour as its
-- scripts read it (the effective foregroundColor), then quits.
command buildStandalone pName, pBack, pFore, pEngine, pKind
   local tDeploy, tScript, tDefault, tWhere
   put the defaultStack into tDefault
   create stack pName
   set the rect of stack pName to 100,100,420,220
   set the backgroundColor of stack pName to pBack
   set the foregroundColor of stack pName to pFore
   set the defaultStack to pName
   switch pKind
      case "button"
         -- a standard button the stack leaves unfilled: the theme's face
         create button "Words"
         set the style of button "Words" to "standard"
         set the rect of button "Words" to 20,20,300,70
         set the textSize of button "Words" to 24
         set the label of button "Words" to "WWWWWWWW"
         -- inside its border
         put "the rect of button" && quote & "Words" & quote into tWhere
         break
      case "menu"
         create button "Words"
         set the style of button "Words" to "menu"
         set the menuMode of button "Words" to "option"
         set the rect of button "Words" to 20,20,300,70
         set the textSize of button "Words" to 24
         set the text of button "Words" to "WWWWWW" & return & "Other"
         set the label of button "Words" to "WWWWWW"
         -- (its arrow at the right is the theme's)
         put "the rect of button" && quote & "Words" & quote into tWhere
         break
      case "flat"
         -- an opaque flat button that sets no colour: the theme draws no
         -- face for it, and it is filled with the stack's white
         create button "Words"
         set the style of button "Words" to "rectangle"
         set the threeD of button "Words" to false
         set the opaque of button "Words" to true
         set the rect of button "Words" to 20,20,300,70
         set the textSize of button "Words" to 24
         set the label of button "Words" to "WWWWWWWW"
         put "the rect of button" && quote & "Words" & quote into tWhere
         break
      default
         create field "Words"
         set the rect of field "Words" to 20,20,300,60
         set the opaque of field "Words" to false
         set the showBorder of field "Words" to false
         set the textSize of field "Words" to 24
         put "WWWWWWWWWWWW" into field "Words"
         put "the formattedRect of line 1 of field" && quote & "Words" & quote into tWhere
   end switch
   put "on openStack" & return & \
         "   send " & quote & "appReport" & quote & " to me in 500 milliseconds" & return & \
         "end openStack" & return & \
         "on appReport" & return & \
         "   local tOut, tPicture, tData, tWidth, tRect, tCount, tLuma, tFace, tFar, tAt" & return & \
         "   put the backgroundColor of this stack & cr & the foregroundColor of this stack & cr & the systemAppearance & cr into tOut" & return & \
         "   export snapshot from this card to tPicture as PNG" & return & \
         "   create invisible image " & quote & "Picture" & quote & return & \
         "   set the text of image " & quote & "Picture" & quote & " to tPicture" & return & \
         "   put the imageData of image " & quote & "Picture" & quote & " into tData" & return & \
         "   put the width of image " & quote & "Picture" & quote & " into tWidth" & return & \
         "   put " & tWhere & " into tRect" & return & \
         "   if word 1 of the name of control " & quote & "Words" & quote & " is " & quote & "button" & quote & " then" & return & \
         "      add 8 to item 1 of tRect" & return & \
         "      add 8 to item 2 of tRect" & return & \
         "      subtract 8 from item 4 of tRect" & return & \
         "      put item 1 of tRect + round((item 3 of tRect - item 1 of tRect) * 0.6) into item 3 of tRect" & return & \
         "   end if" & return & \
         "   repeat with y = item 2 of tRect to item 4 of tRect - 1" & return & \
         "      repeat with x = item 1 of tRect to item 3 of tRect - 1" & return & \
         "         put (y * tWidth + x) * 4 into tAt" & return & \
         "         put round((299 * byteToNum(byte tAt + 2 of tData) + 587 * byteToNum(byte tAt + 3 of tData) + 114 * byteToNum(byte tAt + 4 of tData)) / 1000) into tLuma" & return & \
         "         add 1 to tCount[tLuma]" & return & \
         "      end repeat" & return & \
         "   end repeat" & return & \
         "   repeat for each key k in tCount" & return & \
         "      if tFace is empty or tCount[k] > tCount[tFace] then put k into tFace" & return & \
         "   end repeat" & return & \
         "   put 0 into tFar" & return & \
         "   repeat for each key k in tCount" & return & \
         "      put max(tFar, abs(k - tFace)) into tFar" & return & \
         "   end repeat" & return & \
         "   put tFar & cr & the effective foregroundColor of control " & quote & "Words" & quote & " & cr after tOut" & return & \
         "   put tOut into URL (" & quote & "binfile:" & quote & " & $OXTB7_APP_REPORT)" & return & \
         "   quit 0" & return & \
         "end appReport" into tScript
   set the script of stack pName to tScript
   set the filename of stack pName to sFolder & "/" & pName & ".livecode"
   save stack pName
   put sFolder & "/" & pName & ".livecode" into tDeploy["stackfile"]
   put sFolder & "/" & pName into tDeploy["output"]
   put pEngine into tDeploy["engine"]
   _internal deploy linux tDeploy
   delete stack pName
   set the defaultStack to tDefault
end buildStandalone

-- The standalone pName started under xvfb-run on a pLook desktop: what it
-- wrote
function runStandalone pName, pLook
   local tReport, tTheme
   put sFolder & "/" & pName & "-" & pLook & ".txt" into tReport
   put "#!/bin/sh" & return & "echo" && quote & "'prefer-" & pLook & "'" & quote & return \
         into URL ("binfile:" & sFolder & "/gsettings")
   get shell("chmod +x" && quote & sFolder & "/gsettings" & quote)
   put sFolder & ":" & sPath into $PATH
   if pLook is "dark" then
      put "style" && quote & "oxtb7dark" & quote && "{" & return & \
            "  bg[NORMAL] =" && quote & "#2b2b2b" & quote & return & \
            "  base[NORMAL] =" && quote & "#1e1e1e" & quote & return & \
            "  fg[NORMAL] =" && quote & "#e6e6e6" & quote & return & \
            "  text[NORMAL] =" && quote & "#e6e6e6" & quote & return & \
            "}" & return & \
            "class" && quote & "*" & quote && "style" && quote & "oxtb7dark" & quote & return & \
            "widget_class" && quote & "*" & quote && "style" && quote & "oxtb7dark" & quote & return \
            into URL ("binfile:" & sFolder & "/dark-gtkrc")
      put "GTK2_RC_FILES=" & quote & sFolder & "/dark-gtkrc" & quote & " " into tTheme
   end if
   put tReport into $OXTB7_APP_REPORT
   get shell(tTheme & "timeout 30 xvfb-run -a -s '-screen 0 800x600x24'" && quote & sFolder & "/" & pName & quote && "2>/dev/null")
   put sPath into $PATH
   if there is not a file tReport then return "(the standalone wrote nothing)"
   return URL ("binfile:" & tReport)
end runStandalone
