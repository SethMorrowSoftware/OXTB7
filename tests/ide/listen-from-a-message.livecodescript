script "oxtb7ListenTest"
-- "_internal listen to", with which the Project Browser asks to be told of
-- the changes of the objects it lists. The engine ended with a crash when
-- the handler with it was one the engine had sent a message to, and it had
-- called no command or function yet: there is no "current context" then
-- (MCExecContext::GetObjectHandle).
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/listen-from-a-message.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested (not used here)
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

on startup
   lock messages
   create invisible stack "oxtb7ListenTo"
   unlock messages
   send "listenNow" to me in 10 milliseconds
end startup

-- (it has to be the handler's first command)
on listenNow
   _internal listen to stack "oxtb7ListenTo"
   put "PASS a handler that was sent a message can listen to a stack" & return & "DONE" & return into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end listenNow
