script "oxtb7StandaloneBuilderTest"
-- What the standalone builder makes of a stack's own words: its name, its
-- folder, and the organisation in Preferences.
--
-- revShellWord (revsaveasstandalone): the builder ran sh commands with a
-- standalone's name and folders between single quotes, so a name with an
-- apostrophe ("Bob's Game") broke them (no lib/ folder on SteamOS, no
-- name or identifier in a Mac Info.plist), and one with a quote and a
-- command after it ran that command on the machine that built it. Each
-- name below goes through sh as one word, unchanged, and runs nothing.
--
-- revDefaultIdentifier and revDefaultCopyright (revsblibrary): with an
-- organisation, the Mac bundle identifier and the copyright notices are
-- what they were; with none, "com.<name>" (not "com..<name>") and
-- "<year> All rights reserved worldwide" with one space.
--
-- oxtbStandaloneNames (revfrontscriptlibrary): the Standalone Settings'
-- macOS tab and build targets say "macOS", each tab's label is its
-- words, and the window's title names the pane by its tab's label
-- ("Linux", "macOS"); every name a script or a stack's settings use is
-- as it was.
--
-- The Windows pane (revstandalonesettings, card "Windows"): its "Enable
-- Hi-DPI scaling" check box shows the stack's own setting as the pane
-- opens, ticked when the stack has none, as the builder then makes the
-- standalone Hi-DPI aware. Before, it kept whatever it was last left at,
-- for any stack. And its "Hi-DPI support" heading is in the same font as
-- the pane's other headings. Clicking the box sets the stack's setting
-- as before.
--
-- oxtbStandaloneTargets (revfrontscriptlibrary): the BSD, SteamOS and
-- Haiku panes say "Build for:" before their targets, as the Linux pane
-- does (BSD's and SteamOS's label was empty, Haiku's pane had none), and a
-- pane that shows no target, because this download has no engine for it,
-- says so in a note; a pane that shows one has no note. The Linux pane is
-- left as it is.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/standalone-builder.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut

on startup
   try
      lock messages
      start using stack ($OXTB7_TOOLSET & "/libraries/revsaveasstandalone.livecodescript")
      start using stack ($OXTB7_TOOLSET & "/libraries/revsblibrary.livecodescript")
      start using stack ($OXTB7_TOOLSET & "/libraries/revcommonlibrary.livecodescript")
      get the name of stack ($OXTB7_TOOLSET & "/libraries/revfrontscriptlibrary.livecodescript")
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revstandalonesettings.rev")
      unlock messages
      insert the script of me into back
      checkShellWords
      checkDefaults
      checkMacNames
      checkWindowsPane
      checkTargetPanes
   catch tError
      put "FAIL error:" && line 1 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

-- Home's, which the front script asks where the Toolset is
function revEnvironmentToolsetPath
   return $OXTB7_TOOLSET
end revEnvironmentToolsetPath

command check pName, pGot, pWanted
   if pGot is pWanted then
      put "PASS" && pName & return after sOut
   else
      put "FAIL" && pName & ": got" && quote & pGot & quote & ", wanted" && quote & pWanted & quote & return after sOut
   end if
end check

command checkShellWords
   local tMarker, tName, tGot
   put specialFolderPath("temporary") & "/oxtb7-shell-word-ran" into tMarker
   delete file tMarker
   repeat for each line tName in "MyApp" & return & "Bob's Game" & return & \
         "x'; touch '" & tMarker & "'; echo '" & return & \
         "$(touch " & tMarker & ")" & return & "`touch " & tMarker & "`" & return & \
         "a  b" & quote & "c" & return & "it's" && quote & "quoted" & quote & "'' too"
      -- where shell() runs sh. On Windows it runs cmd.exe, which reads
      -- quotes its own way, and the builder's sh commands (cp, chmod,
      -- plutil) are not run there
      if the platform is not "Win32" then
         put shell("printf '%s' " & revShellWord(tName)) into tGot
         check "sh reads" && tName && "as one word, unchanged", tGot, tName
         check "and runs nothing in" && tName, there is a file tMarker, false
         delete file tMarker
      end if
      -- on every platform: one word in single quotes, none left open in it
      put revShellWord(tName) into tGot
      replace "'\''" with empty in tGot
      check tName && "is in single quotes, each of its own closed", char 1 of tGot is "'" and char -1 of tGot is "'" \
            and "'" is not in char 2 to -2 of tGot, true
   end repeat
   -- an empty one is still a word
   if the platform is not "Win32" then
      check "an empty name is one empty word", shell("printf '[%s]' " & revShellWord(empty)), "[]"
   end if
   check "an empty name is two quotes", revShellWord(empty), "''"
   -- and a plain one is quoted as before
   check "a plain name is quoted as before", revShellWord("/home/me/My App/lib"), "'/home/me/My App/lib'"
end checkShellWords

command checkDefaults
   check "an organisation's identifier is as before", revDefaultIdentifier("Acme Widgets", "My App"), "com.acmewidgets.myapp"
   check "with no organisation, no empty part", revDefaultIdentifier("", "My App"), "com.myapp"
   check "an organisation's copyright is as before", revDefaultCopyright("2026", "Acme Widgets"), "2026 Acme Widgets All rights reserved worldwide"
   check "with no organisation, one space", revDefaultCopyright("2026", ""), "2026 All rights reserved worldwide"
end checkDefaults

command checkMacNames
   local tStack, tTabs, tCard, tName, tOther
   put the long id of stack "revStandaloneSettings" into tStack
   put the long id of group "cards" of card 1 of tStack into tTabs
   put the long id of card "OS X" of tStack into tCard
   -- as saved
   check "the macOS tab is saved as OS X", the label of button "OS X" of tTabs, "OS X"
   check "the General tab is saved with no label", the label of button "General" of tTabs, empty
   dispatch "oxtbStandaloneNames" to stack "revfrontscriptlibrary" with tStack
   check "the macOS tab says macOS", the label of button "OS X" of tTabs, "macOS"
   check "and keeps its name", there is a button "OS X" of tTabs, true
   check "the Linux tab says Linux", the label of button "Unix" of tTabs, "Linux"
   repeat for each item tName in "General,Stacks,Copy Files,Windows,Android,BSD,SteamOS,Haiku"
      check "the" && tName && "tab's label is its words", the label of button tName of tTabs, tName
   end repeat
   repeat for each item tName in "MacOSX PowerPC-32,MacOSX x86-32,MacOSX x86-64,MacOSX arm64"
      check tName && "says macOS" && word 2 of tName, the label of button tName of tCard, "macOS" && word 2 of tName
   end repeat
   -- the title names the pane by its tab's label
   check "a tab names its pane by its label", the script of tTabs contains "& " & quote & " - " & quote & "&(the label of the target)", true
   check "and so does the window as it opens", the script of tStack contains "&" & quote & " - " & quote & "&the label of btn (the short name of this cd of me) of me", true
   check "which is Linux for the UNIX card", the label of button (the short name of card "UNIX" of tStack) of tTabs, "Linux"
   check "and macOS for the OS X card", the label of button (the short name of tCard) of tTabs, "macOS"
   check "and General for the general card", the label of button (the short name of card 1 of tStack) of tTabs, "General"
   -- a stack of the user's with such a tab is left as it is
   lock messages
   create stack "oxtb7 Other Settings"
   set the defaultStack to "oxtb7 Other Settings"
   create group "cards"
   create button "OS X" in group "cards"
   unlock messages
   put the long id of stack "oxtb7 Other Settings" into tOther
   dispatch "oxtbStandaloneNames" to stack "revfrontscriptlibrary" with tOther
   check "another stack's OS X button is left as it is", the label of button "OS X" of group "cards" of card 1 of tOther, empty
end checkMacNames

-- The Windows pane opened for a stack, as the Standalone Settings do: a
-- go with no IDE sends no card messages, so its preOpenCard is sent
function windowsPaneFor pTarget
   local tStack
   put the long id of stack "revStandaloneSettings" into tStack
   set the cRevTargetStack of tStack to pTarget
   set the defaultStack to "revStandaloneSettings"
   lock messages
   go card "Windows" of stack "revStandaloneSettings"
   unlock messages
   send "preOpenCard" to card "Windows" of stack "revStandaloneSettings"
   return the hilite of button "usePixelScaling" of card "Windows" of tStack
end windowsPaneFor

command checkWindowsPane
   local tStack, tCard, tSettingsA, tName
   put the long id of stack "revStandaloneSettings" into tStack
   put the long id of card "Windows" of tStack into tCard
   lock messages
   go card 1 of stack "revStandaloneSettings"
   repeat for each item tName in "oxtb7 Hi-DPI Off,oxtb7 Hi-DPI On,oxtb7 Hi-DPI Unset"
      create stack tName
   end repeat
   put false into tSettingsA["Windows,usePixelScaling"]
   set the customProperties["cRevStandaloneSettings"] of stack "oxtb7 Hi-DPI Off" to tSettingsA
   put true into tSettingsA["Windows,usePixelScaling"]
   set the customProperties["cRevStandaloneSettings"] of stack "oxtb7 Hi-DPI On" to tSettingsA
   put "Windows" into tSettingsA["Windows"]
   delete variable tSettingsA["Windows,usePixelScaling"]
   set the customProperties["cRevStandaloneSettings"] of stack "oxtb7 Hi-DPI Unset" to tSettingsA
   unlock messages
   check "a stack set to scale shows the box ticked", windowsPaneFor("oxtb7 Hi-DPI On"), true
   lock messages
   go card 1 of stack "revStandaloneSettings"
   unlock messages
   check "a stack set not to scale shows it clear", windowsPaneFor("oxtb7 Hi-DPI Off"), false
   lock messages
   go card 1 of stack "revStandaloneSettings"
   unlock messages
   -- the builder makes a stack with no setting Hi-DPI aware
   check "a stack with no setting shows it ticked, after one that was clear", windowsPaneFor("oxtb7 Hi-DPI Unset"), true
   -- clicking it sets the stack's own setting, as before
   set the hilite of button "usePixelScaling" of tCard to false
   send "mouseUp" to button "usePixelScaling" of tCard
   get the customProperties["cRevStandaloneSettings"] of stack "oxtb7 Hi-DPI Unset"
   check "clicking it sets the stack's setting", it["Windows,usePixelScaling"], false
   check "and leaves its other settings", it["Windows"], "Windows"
   -- the headings
   check "the Hi-DPI heading's font is the UAC heading's", the effective textFont of field "HiDPI Label" of tCard, the effective textFont of field "UAC Label" of tCard
   check "and its size", the effective textSize of field "HiDPI Label" of tCard, the effective textSize of field "UAC Label" of tCard
   check "and its style", the effective textStyle of field "HiDPI Label" of tCard, the effective textStyle of field "UAC Label" of tCard
   lock messages
   go card 1 of stack "revStandaloneSettings"
   unlock messages
end checkWindowsPane

-- pPane's card open, its targets shown as pShown says (the pane's own
-- preOpenCard shows each whose engine there is), then the front script's
-- handler, as it runs once the card is open
command targetPane pPane, pShown
   local tGroup
   lock messages
   go card pPane of stack "revStandaloneSettings"
   unlock messages
   put the long id of group (pPane & "Flavors") of card pPane of stack "revStandaloneSettings" into tGroup
   repeat with i = 1 to the number of buttons of tGroup
      set the visible of button i of tGroup to pShown
   end repeat
   dispatch "oxtbStandaloneTargets" to stack "revfrontscriptlibrary" with the long id of card pPane of stack "revStandaloneSettings"
end targetPane

function fieldsNamed pCard, pName
   local tCount
   put 0 into tCount
   repeat with i = 1 to the number of fields of pCard
      if the short name of field i of pCard is pName then add 1 to tCount
   end repeat
   return tCount
end fieldsNamed

command checkTargetPanes
   local tStack, tLinux, tCard, tLabel
   put the long id of stack "revStandaloneSettings" into tStack
   put the long id of field "Label Field" of group "Flavors" of card "UNIX" of tStack into tLinux
   check "the Linux pane says Build for:", the text of tLinux, "Build for:"
   -- BSD, with no engine and with one
   put the long id of card "BSD" of tStack into tCard
   check "BSD's label had no words", the text of field "Label Field" of group "BSDFlavors" of tCard, empty
   targetPane "BSD", false
   put the long id of field "Label Field" of group "BSDFlavors" of tCard into tLabel
   check "BSD says Build for:", the text of tLabel, "Build for:"
   check "in the Linux pane's margins", the margins of tLabel, the margins of tLinux
   check "BSD with no engine has a note", the visible of field "oxtbNoEngine" of tCard, true
   check "which names FreeBSD", "no engine to build for FreeBSD." is in the text of field "oxtbNoEngine" of tCard, true
   check "and says where to read how", "Help > User Guide, under" && quote & "Making an application" & quote is in the text of field "oxtbNoEngine" of tCard, true
   check "the note is below the tabs and above Include:", the top of field "oxtbNoEngine" of tCard >= the top of tLabel \
         and the bottom of field "oxtbNoEngine" of tCard <= the top of group "BSD" of tCard + 2, true
   check "and inside the window", the right of field "oxtbNoEngine" of tCard <= the width of tStack, true
   targetPane "BSD", true
   check "BSD with an engine has no note", the visible of field "oxtbNoEngine" of tCard, false
   check "and one note, not two", fieldsNamed(tCard, "oxtbNoEngine"), 1
   -- SteamOS, with one of its two engines
   put the long id of card "SteamOS" of tStack into tCard
   targetPane "SteamOS", true
   set the visible of button "SteamOS arm64" of group "SteamOSFlavors" of tCard to false
   dispatch "oxtbStandaloneTargets" to stack "revfrontscriptlibrary" with tCard
   check "SteamOS says Build for:", the text of field "Label Field" of group "SteamOSFlavors" of tCard, "Build for:"
   check "SteamOS with an engine has no note", there is a field "oxtbNoEngine" of tCard, false
   -- Haiku, which had no label
   put the long id of card "Haiku" of tStack into tCard
   check "Haiku had no label", there is a field "oxtbBuildFor" of tCard, false
   targetPane "Haiku", false
   check "Haiku says Build for:", the text of field "oxtbBuildFor" of tCard, "Build for:"
   check "where the Linux pane does", the rect of field "oxtbBuildFor" of tCard, the rect of tLinux
   check "Haiku with no engine has a note", the visible of field "oxtbNoEngine" of tCard, true
   check "which names Haiku", "no engine to build for Haiku." is in the text of field "oxtbNoEngine" of tCard, true
   targetPane "Haiku", true
   check "Haiku with an engine has no note", the visible of field "oxtbNoEngine" of tCard, false
   check "and one label, not two", fieldsNamed(tCard, "oxtbBuildFor"), 1
   -- the Linux pane is left as it is
   put the long id of card "UNIX" of tStack into tCard
   lock messages
   go tCard
   unlock messages
   dispatch "oxtbStandaloneTargets" to stack "revfrontscriptlibrary" with tCard
   check "the Linux pane gets no note", there is a field "oxtbNoEngine" of tCard, false
   lock messages
   go card 1 of stack "revStandaloneSettings"
   unlock messages
end checkTargetPanes
