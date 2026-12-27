script "oxtb7ScriptEditorPanesTest"
-- Two lists of the Script Editor (palettes/revscripteditor.rev) that are
-- made once for what they come from:
--
-- * The Variables pane. When a script ran or was paused, it listed every
--   global and every environment variable above the script's own
--   variables, though "Show Global Variables" was off. As the pane was
--   shown it first drew the names of the list it had (every global) and so
--   looked them up in the script that was now paused, which declared them
--   there; then they were among the script's globals. It now makes its list
--   anew when another script, or none, is paused.
-- * The words' colours. They were worked out twice for each window that
--   opened. They are worked out when what they come from has changed
--   (seColorizationEnsure): the colours of the preferences, and whether
--   the editor is dark.
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/script-editor-panes.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut, sPaused, sAsked

on startup
   local tError
   try
      insert the script of me into front
      lock messages
      get the name of stack ($OXTB7_TOOLSET & "/palettes/revscripteditor.rev")
      unlock messages
      checkTheVariables
      checkTheColours
   catch tError
      put "FAIL error:" && line 1 to 3 of tError & return after sOut
   end try
   put "DONE" & return after sOut
   put sOut into URL ("binfile:" & $OXTB7_TEST_OUT)
   lock messages
   quit 0
end startup

command check pWhat, pOk
   if pOk is true then
      put "PASS" && pWhat & return after sOut
   else
      put "FAIL" && pWhat & return after sOut
   end if
end check

----------------------------------------------------------------
-- What the IDE's debugger would say: a script is paused, or none is

function seGetDebugContext
   return sPaused
end seGetDebugContext

function revDebuggerGlobalNames
   return "$HOME" & return & "$PATH" & return & "gOther" & return & "gUsed"
end revDebuggerGlobalNames

-- three lines of its own variables, then the globals that it declares, and
-- those that something has looked up as globals in it
function revDebuggerVariableNames pContext
   local tGlobals, tLine
   put "gUsed" into tGlobals
   repeat for each line tLine in sAsked
      if item 2 of tLine is item 1 of pContext and item 3 of tLine is true and item 1 of tLine is not among the items of tGlobals then
         put comma & item 1 of tLine after tGlobals
      end if
   end repeat
   return "tOne,tTwo" & return & "it" & return & return & tGlobals
end revDebuggerVariableNames

function revDebuggerLocalNames
   return "tOne" & return & "tTwo" & return & "it"
end revDebuggerLocalNames

function revDebuggerGetValue pName, pContext, pElements, pIsGlobal
   put pName & comma & item 1 of pContext & comma & (pIsGlobal is true) & return after sAsked
   return "value of" && pName
end revDebuggerGetValue

function revScriptEditorTemplate
   return the long id of stack "revSETemplate"
end revScriptEditorTemplate

function revMetadataGet
   return empty
end revMetadataGet

----------------------------------------------------------------

function thePane
   return the long id of group "Variables" of group "Panes" of card "Main" of stack "revSETemplate"
end thePane

-- the names that the pane shows, from the top
function theNames
   local tTree, tNames, i
   put the long id of group "Tree" of thePane() into tTree
   repeat with i = 1 to the number of groups of tTree
      if there is a field "Label" of group i of tTree and the visible of group i of tTree then
         put the top of group i of tTree & comma & the text of field "Label" of group i of tTree & return after tNames
      end if
   end repeat
   sort lines of tNames numeric by item 1 of each
   repeat with i = 1 to the number of lines of tNames
      delete item 1 of line i of tNames
   end repeat
   replace return with comma in tNames
   delete last char of tNames
   return tNames
end theNames

command checkTheVariables
   local tPane, tGlobals
   put thePane() into tPane
   lock messages
   set the rect of stack "revSETemplate" to 100,100,900,900
   set the rect of tPane to 100,500,800,800
   unlock messages
   put empty into sPaused
   send "paneOpenControl" to tPane
   send "paneResizeControl" to tPane
   check "a pane that has been opened and not filled is empty", theNames() is empty
   
   send "update" to tPane
   put "$HOME,$PATH,gOther,gUsed" into tGlobals
   check "with no script paused it lists every global", theNames() is tGlobals
   if theNames() is not tGlobals then put "  " & theNames() & return after sOut
   
   -- a script pauses: the IDE shows the pane, then has it filled
   put empty into sAsked
   put "1,button id 1003 of card id 1002 of stack " & quote & "Test" & quote & ",mouseUp,3" into sPaused
   send "paneResizeControl" to tPane
   check "as the pane is shown, no other global is looked up in the paused script", \
         not (sAsked contains "$HOME" or sAsked contains "gOther")
   send "update" to tPane
   check "it lists the script's variables and the globals it declares", theNames() is "gUsed,it,tOne,tTwo"
   if theNames() is not "gUsed,it,tOne,tTwo" then put "  " & theNames() & return after sOut
   
   -- the next line of the same script
   put 4 into item -1 of sPaused
   send "update" to tPane
   check "and still does at the next line", theNames() is "gUsed,it,tOne,tTwo"
   
   put empty into sPaused
   put empty into sAsked
   send "paneResizeControl" to tPane
   check "when it has run on, the pane shown again lists every global", theNames() is tGlobals
   if theNames() is not tGlobals then put "  " & theNames() & return after sOut
   check "and does not look for the script's own variables", not (sAsked contains "tOne")
end checkTheVariables

----------------------------------------------------------------

-- the colours that the editor uses now
function theColours
   local tColours
   put value("seColorizationConfigClasses()", stack "revNewScriptEditor") into tColours["classes"]
   put value("seColorizationConfigKeywords()", stack "revNewScriptEditor") into tColours["keywords"]
   return tColours
end theColours

-- the colours worked out from the preferences as they are, as they were for
-- each window
function theColoursAnew
   send "seColorizationInit" to stack "revNewScriptEditor"
   return theColours()
end theColoursAnew

command checkTheColours
   local tScheme, tFirst, tPlain
   lock messages
   create stack "revPreferences"
   unlock messages
   put "cScriptEditor,colorization,scheme" into tScheme
   send "sePrefInit" to stack "revNewScriptEditor"
   put theColours() into tFirst
   check "the editor has its words' colours", tFirst["keywords"]["answer color"] is not empty \
         and tFirst["keywords"]["if color"] is not empty and tFirst["classes"]["singlecomment color"] is not empty
   check "the ones that its preferences give", tFirst is theColoursAnew()
   send "sePrefInit" to stack "revNewScriptEditor"
   check "and the same when its preferences are read again", theColours() is tFirst
   
   set the tScheme of stack "revPreferences" to "no colorization"
   send "sePrefInit" to stack "revNewScriptEditor"
   put theColours() into tPlain
   check "another scheme gives other colours", tPlain is not tFirst and tPlain["keywords"]["if color"] is not empty
   check "the ones that its preferences give then", tPlain is theColoursAnew()
   
   set the tScheme of stack "revPreferences" to "default"
   send "sePrefInit" to stack "revNewScriptEditor"
   check "and the first scheme its own again", theColours() is tFirst
end checkTheColours
