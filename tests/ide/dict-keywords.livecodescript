script "oxtb7DictKeywordsTest"
-- The word at the caret, looked up in the Dictionary by the Script
-- Editor's documentation pane (revDocumentationLookupKeyword of
-- palettes/revdocumentationlibrary.rev). It took the whole index of the
-- Dictionary, Documentation/dict.index, apart for its first word, which
-- made the Script Editor slow to open on a small computer. It now reads
-- Documentation/dict.keywords, the same answers made beforehand by
-- tools/ide_fixes/dict-keywords.livecodescript:
--
-- * the list belongs to the index: its first line is the index's size, and
--   it answers for every keyword what the index does, in the order that a
--   64-bit engine finds the entries in
-- * the library uses the list while it does, and the index itself when the
--   index is another one or there is no list
--
-- If it fails after a change to dict.index, make the list again (the
-- script above says how).
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/dict-keywords.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut, sFolder, sWork

on startup
   local tError
   try
      insert the script of me into back
      checkTheList
      checkTheFallback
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
   return sFolder
end revEnvironmentDocumentationPath

-- the library as it is when the IDE has started: it has looked nothing up
command freshLibrary pFolder
   put pFolder into sFolder
   lock messages
   if there is a stack "revDocumentationLibrary" then
      stop using stack "revDocumentationLibrary"
      delete stack "revDocumentationLibrary"
   end if
   get the name of stack ($OXTB7_TOOLSET & "/palettes/revdocumentationlibrary.rev")
   start using stack "revDocumentationLibrary"
   unlock messages
end freshLibrary

-- each keyword's entries, "id,type" lines, as the index has them
function entriesOf pIndex
   local tEntries, tKey, tWord
   repeat for each key tKey in pIndex
      put pIndex[tKey]["Keyword"] into tWord
      if tEntries[tWord] is not empty then put return after tEntries[tWord]
      put pIndex[tKey]["ID"] & comma & pIndex[tKey]["Type"] after tEntries[tWord]
   end repeat
   return tEntries
end entriesOf

function sorted pLines
   sort lines of pLines
   return pLines
end sorted

command checkTheList
   local tDocs, tList, tIndex, tEntries, tWord, tGot, tWrong, tOrder, tMore, tCount
   put $OXTB7_TOOLSET & "/../Documentation" into tDocs
   put url ("binfile:" & tDocs & "/dict.keywords") into tList
   put url ("binfile:" & tDocs & "/dict.index") into tIndex
   check "dict.keywords is there, with the size of the dict.index beside it", \
         the number of bytes in tIndex > 0 and line 1 of tList is the number of bytes in tIndex
   put entriesOf(arrayDecode(tIndex)) into tEntries
   put the number of lines of the keys of tEntries into tCount
   check "it has a line for each of the Dictionary's" && tCount && "keywords", \
         tCount > 2000 and the number of lines of tList is tCount + 1
   freshLibrary tDocs
   repeat for each key tWord in tEntries
      put revDocumentationLookupKeyword(tWord) into tGot
      if the number of lines of tGot > 1 then add 1 to tMore
      if sorted(tGot) is not sorted(tEntries[tWord]) then
         put tWord & comma after tWrong
      else if tGot is not tEntries[tWord] then
         put tWord & comma after tOrder
      end if
   end repeat
   check "each keyword has the entries that the index gives it", tWrong is empty
   if tWrong is not empty then put "  " & char 1 to 300 of tWrong & return after sOut
   check "a few keywords have more than one", tMore > 20
   -- a 32-bit engine goes through an array's keys in an order of its own
   if the processor contains "64" then
      check "in the order that the index gives them", tOrder is empty
      if tOrder is not empty then put "  " & char 1 to 300 of tOrder & return after sOut
   end if
   check "button is a keyword and an object", revDocumentationLookupKeyword("button") contains ",keyword" \
         and revDocumentationLookupKeyword("button") contains ",object"
   check "capitals make no difference", revDocumentationLookupKeyword("BUTTON") is revDocumentationLookupKeyword("button")
   check "a word that is no keyword has no entry", revDocumentationLookupKeyword("tNoSuchWord") is empty
end checkTheList

-- A folder with a small index of its own, with and without a list that
-- belongs to it. The list says something else than the index, to tell which
-- of the two answers
command checkTheFallback
   local tIndex, tBytes, tFolder
   put specialFolderPath("temporary") & "/oxtb7-dict-keywords-" & the milliseconds into sWork
   create folder sWork
   put "alpha" into tIndex[1]["Keyword"]
   put 11 into tIndex[1]["ID"]
   put "command" into tIndex[1]["Type"]
   put "beta" into tIndex[2]["Keyword"]
   put 12 into tIndex[2]["ID"]
   put "function" into tIndex[2]["Type"]
   put arrayEncode(tIndex) into tBytes
   put tBytes into url ("binfile:" & sWork & "/dict.index")
   
   freshLibrary sWork
   check "with no list, the index answers", revDocumentationLookupKeyword("alpha") is "11,command" \
         and revDocumentationLookupKeyword("beta") is "12,function"
   
   put the number of bytes in tBytes & return & "alpha" & tab & "21,command|22,keyword" & return \
         into url ("binfile:" & sWork & "/dict.keywords")
   freshLibrary sWork
   put the folder into tFolder
   check "with the index's own list, the list answers", revDocumentationLookupKeyword("alpha") is "21,command" & return & "22,keyword" \
         and revDocumentationLookupKeyword("beta") is empty
   check "and the current folder is left as it was", the folder is tFolder
   
   put the number of bytes in tBytes + 1 & return & "alpha" & tab & "21,command" & return \
         into url ("binfile:" & sWork & "/dict.keywords")
   freshLibrary sWork
   check "with a list of another index, the index answers", revDocumentationLookupKeyword("alpha") is "11,command"
   
   delete file (sWork & "/dict.index")
   delete file (sWork & "/dict.keywords")
   delete folder sWork
end checkTheFallback
