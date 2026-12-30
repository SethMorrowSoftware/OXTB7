script "oxtb7DictionarySearchTest"
-- The Dictionary's list, as the search box and the tree of categories
-- choose from it. A search sorted the entries it had found at each letter,
-- with two functions called for each of the 2,380 entries, which a
-- Raspberry Pi Zero needed most of a second for (LittleNemo,
-- openxtalk.org p=27994). updateDataStore of palettes/revdictionary.rev now
-- keeps all of them in order and takes the ones that match. It takes them
-- from the lines of Documentation/dict.rows (dictionary-opening tests
-- those), where it had the array of dict.index.
--
-- The handlers it had are in tools/ide_fixes/scripts/dictionary-stack.old.txt.
-- Both are given the Dictionary's own entries and the same searches,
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

local sOut, sIndex, sKeys

on startup
   try
      insert the script of me into back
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

-- where the library looks for the Dictionary's files
function revEnvironmentDocumentationPath
   return $OXTB7_TOOLSET & "/../Documentation"
end revEnvironmentDocumentationPath

command checkTheSearch
   local tFile, tScript, tOld, tLibrary, tCases, tCase, tWas, tNew, tKey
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
   repeat for each key tKey in sIndex
      put tKey into sKeys[sIndex[tKey]["ID"] & tab & sIndex[tKey]["Keyword"] & tab & sIndex[tKey]["Type"]]
   end repeat
   
   makeOld tOld, tScript
   makeNew tScript
   
   put aLibrary() into tLibrary
   -- what is searched for, the category and its kind, the column and its direction
   -- (the list opens sorted by "'Keyword'", which is no column: by the keywords alone)
   put "/all/All/'Keyword'/ascending" & return into tCases
   put "scr/all/All/'Keyword'/ascending" & return after tCases
   put "/all/All/Keyword/ascending" & return after tCases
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
      put sameKeys(the result) into tWas
      send "testSearch" && quote & tCase & quote to stack "oxtb7DictNew"
      put keysOf(the result) into tNew
      if tCase begins with "no such" then
         check "nothing is found for" && tCase, tWas is empty and tNew is empty
         next repeat
      end if
      check "the same" && the number of lines of tWas && "entries for" && tCase, \
            tWas is not empty and sorted(tWas) is sorted(tNew)
      check "in the same order", inOrder(tWas, item 4 of tCase) is inOrder(tNew, item 4 of tCase)
   end repeat
end checkTheSearch

-- a stack with the handlers that chose the entries, from the array of the index
command makeOld pHandlers, pScript
   local tScript
   put "local sFilter, sFilterType, sSearchText, sData, sSortKey, sSortType, sSortDirection, sCaseSensitive" & return & \
         "local sCombinedSortKey, sDataStoreMap" & return into tScript
   put handlersOf(pScript, "updateDataStoreState") after tScript
   put handlersOf(pHandlers, "updateDataStore,searchFilterMatch,categoryFilterMatch,dataStoreSort,stringInvert,qsGetSortKey") after tScript
   put "command testData pData" & return & "put pData into sData" & return & "end testData" & return after tScript
   makeOne "oxtb7DictOld", tScript, "sDataStoreMap[tRow]"
   dispatch "testData" to stack "oxtb7DictOld" with sIndex
end makeOld

-- and one with those that choose them now, from the lines of the library
command makeNew pScript
   local tScript
   put "local sFilter, sFilterType, sSearchText, sSortKey, sSortType, sSortDirection, sCaseSensitive" & return & \
         "local sCombinedSortKey, sDataStoreMap, sOrder, sOrdered, sRows, sRowCount, sColumns, sAll, sNumbers" & return into tScript
   put handlersOf(pScript, "updateDataStoreState,updateDataStore,dataStoreEnsure,columnNumber,rowNumbers," & \
         "dataStoreGetDataOfItem,categoryFilter,dataStoreSort,stringInvert") after tScript
   put "function testEntry pRow" & return & "get dataStoreGetDataOfItem(pRow)" & return & \
         "return it[" & quote & "ID" & quote & "] & tab & it[" & quote & "Keyword" & quote & "] & tab & it[" & quote & "Type" & quote & "]" & return & \
         "end testEntry" & return after tScript
   makeOne "oxtb7DictNew", tScript, "testEntry(tRow)"
end makeNew

-- pScript's stack, which answers testSearch with pEntry for each row that it has
command makeOne pName, pScript, pEntry
   put "command testSearch pCase" & return & "local tRow, tRows" & return & \
         "set the itemDelimiter to slash" & return & \
         "put item 1 of pCase into sSearchText" & return & "put item 2 of pCase into sFilter" & return & \
         "put item 3 of pCase into sFilterType" & return & "get item 4 to 5 of pCase" & return & \
         "set the itemDelimiter to comma" & return & "replace slash with comma in it" & return & \
         "updateDataStore item 1 of it, empty, item 2 of it, empty, true" & return & \
         "repeat with tRow = 1 to the dgNumberOfRecords of group " & quote & "Grid" & quote & " of me" & return & \
         "put" && pEntry && "& return after tRows" & return & "end repeat" & return & \
         "return tRows" & return & "end testSearch" & return after pScript
   lock messages
   create invisible stack pName
   set the name of card 1 of stack pName to "Index"
   set the defaultStack to pName
   create group "Grid"
   set the script of stack pName to pScript
   check "the script of" && pName && "compiles", the result is empty
   unlock messages
end makeOne

function handlersOf pScript, pNames
   local tName, tHandlers
   repeat for each item tName in pNames
      put handlerOf(pScript, tName) & return after tHandlers
   end repeat
   return tHandlers
end handlersOf

-- the index's keys, one for the entries that are alike (codeunits is in it twice)
function sameKeys pKeys
   local tKey, tEntries
   repeat for each line tKey in pKeys
      put sIndex[tKey]["ID"] & tab & sIndex[tKey]["Keyword"] & tab & sIndex[tKey]["Type"] & return after tEntries
   end repeat
   return keysOf(tEntries)
end sameKeys

-- the index's keys of the entries that the list has now
function keysOf pEntries
   local tEntry, tKeys
   repeat for each line tEntry in pEntries
      put sKeys[tEntry] & return after tKeys
   end repeat
   return tKeys
end keysOf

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
