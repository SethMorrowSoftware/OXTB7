script "oxtb7DictionarySearchTest"
-- The Dictionary's list, as the search box and the tree of categories
-- choose from it. A search sorted the entries it had found at each letter,
-- with two functions called for each of the 2,380 entries, which a
-- Raspberry Pi Zero needed most of a second for (LittleNemo,
-- openxtalk.org p=27994). updateDataStore of palettes/revdictionary.rev now
-- keeps all of them in order and takes the ones that match.
--
-- The handlers it had are in tools/ide_fixes/scripts/dictionary-stack.old.txt.
-- Both are given the Dictionary's own index and the same searches,
-- categories and columns to sort by, and must show the same entries in the
-- same order. (Entries that are alike in what they are sorted by, such as
-- the two "add"s, had no order of their own: it could change from one
-- search to the next.)
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/dictionary-search.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut, sIndex

on startup
   try
      checkTheSearch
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

command checkTheSearch
   local tFile, tScript, tOld, tLibrary, tCases, tCase, tWas, tIs, tAll, tNew
   put the filename of me into tFile
   set the itemDelimiter to "/"
   put URL ("file:" & item 1 to -4 of tFile & "/tools/ide_fixes/scripts/dictionary-stack.old.txt") into tOld
   set the itemDelimiter to comma
   lock messages
   put the script of stack ($OXTB7_TOOLSET & "/palettes/revdictionary.rev") into tScript
   get the name of stack ($OXTB7_TOOLSET & "/palettes/revdocumentationlibrary.rev")
   unlock messages
   start using stack "revDocumentationLibrary"
   put arrayDecode(URL ("binfile:" & $OXTB7_TOOLSET & "/../Documentation/dict.index")) into sIndex
   
   makeOne "oxtb7DictOld", tOld, tScript
   makeOne "oxtb7DictNew", tScript, tScript
   check "the list is sorted anew when the entries are read in", \
         tScript contains "revDocumentationDictionaryIndex() into sData" and tScript contains "put empty into sOrder"
   
   put aLibrary() into tLibrary
   -- what is searched for, the category and its kind, the column and its direction
   put "/all/All/Keyword/ascending" & return into tCases
   put "s/all/All/Keyword/ascending" & return after tCases
   put "scr/all/All/Keyword/ascending" & return after tCases
   put "SCR/all/All/Keyword/ascending" & return after tCases
   put "scr/all/All/Keyword/descending" & return after tCases
   put "/all/All/Type/ascending" & return after tCases
   put "text/all/All/Type/ascending" & return after tCases
   put "text/all/All/Type/descending" & return after tCases
   put "text/function/Language/Type/descending" & return after tCases
   put "/command/Language/Keyword/ascending" & return after tCases
   put "e/command/Language/Library/ascending" & return after tCases
   put "/" & tLibrary & "/Library/Keyword/ascending" & return after tCases
   put "/Library Category//Library/descending" & return after tCases
   put "/Object Category//Keyword/ascending" & return after tCases
   put "o/Button/Object/Keyword/ascending" & return after tCases
   put "no such entry/all/All/Keyword/ascending" & return after tCases
   repeat for each line tCase in tCases
      set the itemDelimiter to "/"
      send "testSearch" && quote & tCase & quote to stack "oxtb7DictOld"
      put the result into tWas
      send "testSearch" && quote & tCase & quote to stack "oxtb7DictNew"
      put the result into tNew
      if tCase begins with "no such" then
         check "nothing is found for" && tCase, tWas is empty and tNew is empty
         next repeat
      end if
      check "the same" && the number of lines of tWas && "entries for" && tCase, \
            tWas is not empty and sorted(tWas) is sorted(tNew)
      check "in the same order", inOrder(tWas, item 4 of tCase) is inOrder(tNew, item 4 of tCase)
   end repeat
end checkTheSearch

-- a stack with the handlers that choose the entries, from pHandlers, and the
-- rest of what they need from the Dictionary's script
command makeOne pName, pHandlers, pScript
   local tScript, tName
   put "local sFilter, sFilterType, sSearchText, sData, sSortKey, sSortType, sSortDirection, sCaseSensitive" & return & \
         "local sCombinedSortKey, sDataStoreMap, sOrder, sOrdered" & return into tScript
   repeat for each item tName in "updateDataStoreState,searchFilterMatch,categoryFilterMatch"
      put handlerOf(pScript, tName) & return after tScript
   end repeat
   repeat for each item tName in "updateDataStore,dataStoreSort,stringInvert,qsGetSortKey"
      put handlerOf(pHandlers, tName) & return after tScript
   end repeat
   put "command testData pData" & return & "put pData into sData" & return & "end testData" & return after tScript
   put "command testSearch pCase" & return & "local tRow, tRows" & return & \
         "set the itemDelimiter to slash" & return & \
         "put item 1 of pCase into sSearchText" & return & "put item 2 of pCase into sFilter" & return & \
         "put item 3 of pCase into sFilterType" & return & "get item 4 to 5 of pCase" & return & \
         "set the itemDelimiter to comma" & return & "replace slash with comma in it" & return & \
         "updateDataStore item 1 of it, empty, item 2 of it, empty, true" & return & \
         "repeat with tRow = 1 to the number of lines of the keys of sDataStoreMap" & return & \
         "put sDataStoreMap[tRow] & return after tRows" & return & "end repeat" & return & \
         "return tRows" & return & "end testSearch" & return after tScript
   lock messages
   create invisible stack pName
   set the name of card 1 of stack pName to "Test"
   set the script of stack pName to tScript
   check "the script of" && pName && "compiles", the result is empty
   unlock messages
   dispatch "testData" to stack pName with sIndex
end makeOne

function handlerOf pScript, pName
   local tLine, tHandler
   repeat for each line tLine in pScript
      if tHandler is empty then
         get word 1 to 3 of tLine
         if word 1 of it is "private" then delete word 1 of it
         if not (word 1 of it is among the items of "command,function" and word 2 of it is pName) then next repeat
      end if
      put tLine & return after tHandler
      if word 1 to 2 of tLine is ("end" && pName) then return tHandler
   end repeat
   throw "no handler" && pName
end handlerOf

-- a library that has entries
function aLibrary
   local tKey
   repeat for each key tKey in sIndex
      if sIndex[tKey]["Library"] is not empty then return sIndex[tKey]["Library"]
   end repeat
end aLibrary

function sorted pLines
   sort lines of pLines numeric
   return pLines
end sorted

-- what the entries are sorted by, in the order they are shown
function inOrder pRows, pColumn
   local tRow, tWords
   repeat for each line tRow in pRows
      put sIndex[tRow][pColumn] & tab & sIndex[tRow]["Keyword"] & return after tWords
   end repeat
   return tWords
end inOrder
