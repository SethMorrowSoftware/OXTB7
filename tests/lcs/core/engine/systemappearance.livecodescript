script "CoreEngineSystemAppearance"
-- OXTB7: the systemAppearance is "light" or "dark", and reading it is
-- cheap. The IDE reads it several times for every stack it opens; until
-- 7.4.5 each read on macOS started the `defaults` tool, and an Intel Mac
-- then waited for minutes while the IDE started.

on TestSystemAppearanceIsLightOrDark
   TestAssert "the systemAppearance is light or dark", the systemAppearance is among the items of "light,dark"
end TestSystemAppearanceIsLightOrDark

on TestSystemAppearanceIsWhatMacOSSays
   if the platform is not "MacOS" then
      TestSkip "the systemAppearance is what `defaults` prints", "only macOS keeps it there"
      exit TestSystemAppearanceIsWhatMacOSSays
   end if
   local tSays, tExpected
   put shell("defaults read -g AppleInterfaceStyle 2>/dev/null") into tSays
   if tSays contains "Dark" then
      put "dark" into tExpected
   else
      put "light" into tExpected
   end if
   TestAssert "the systemAppearance is what `defaults read -g AppleInterfaceStyle` prints", the systemAppearance is tExpected
end TestSystemAppearanceIsWhatMacOSSays

on TestSystemAppearanceIsCheapToReadOnMacOS
   if the platform is not "MacOS" then
      TestSkip "reading the systemAppearance 500 times takes under 2 seconds", "only macOS started a tool for each read"
      exit TestSystemAppearanceIsCheapToReadOnMacOS
   end if
   local tStart, tValue
   put the milliseconds into tStart
   repeat 500 times
      put the systemAppearance into tValue
   end repeat
   TestAssert "reading the systemAppearance 500 times takes under 2 seconds", the milliseconds - tStart < 2000
end TestSystemAppearanceIsCheapToReadOnMacOS
