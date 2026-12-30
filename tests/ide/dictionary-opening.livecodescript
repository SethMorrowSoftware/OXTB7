script "oxtb7DictionaryOpeningTest"
-- What the Dictionary no longer does each time it opens. A Raspberry Pi
-- Zero needed ten seconds to open it, and seven to open it again
-- (LittleNemo, openxtalk.org p=28022).
--
-- * Its list was made from Documentation/dict.index, an array of 2,380
--   entries with 22 values each. The lines of Documentation/dict.rows say
--   the same, in the order the list opens in, and are made beforehand by
--   tools/ide_fixes/dict-rows.livecodescript:
--     1. each line is an entry of the index, whole, and none is missing;
--     2. they are in the order of their keywords;
--     3. without the file, or with one that belongs to another index, the
--        library makes the lines from the index.
-- * Its tree of categories, 36 branches, was deleted and made anew. A
--   branch is made when it is first to be seen, and the tree is kept while
--   the Dictionary opens with the same one.
-- * As it was first moved, resized or closed, the library read the
--   Resource Center's 8 MB from the disk, to ask whether it was minimised.
--
-- What the window shows is checked in the IDE, by the tour's step
-- dictionary (tools/ci/ui-tour.livecodescript).
--
-- Run by tools/ci/ide_checks.py with the IDE engine, no IDE:
--
--    oxtb7 -ui tests/ide/dictionary-opening.livecodescript
--
--    OXTB7_TOOLSET   the Toolset folder tested
--    OXTB7_TEST_OUT  file to write the results to: a PASS or FAIL line
--                    for each check, then DONE

local sOut, sFolder

on startup
   local tError, tPart
   insert the script of me into back
   repeat for each item tPart in "checkTheRows,checkTheFallback,checkTheTree,checkThePreferences"
      try
         send tPart to me
      catch tError
         put "FAIL error in" && tPart & ":" && line 1 to 3 of tError & return after sOut
      end try
   end repeat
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

-- the library as it is when the IDE has started: it has read nothing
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

-- a line for each entry of an index, as dict.rows has them, in no order
function linesOf pIndex
   local tKey, tColumn, tColumns, tValue, tLines
   put revDocumentationDictionaryIndexColumns() into tColumns
   repeat for each key tKey in pIndex
      repeat for each line tColumn in tColumns
         put pIndex[tKey][tColumn] into tValue
         replace return with space in tValue
         replace tab with space in tValue
         put tValue & tab after tLines
      end repeat
      put return into the last char of tLines
   end repeat
   return tLines
end linesOf

function sorted pLines
   set the caseSensitive to true
   sort lines of pLines
   return pLines
end sorted

-- the keywords of the lines, and those in order
function keywordsOf pLines
   local tLine, tWords
   set the itemDelimiter to tab
   repeat for each line tLine in pLines
      put item 2 of tLine & return after tWords
   end repeat
   return tWords
end keywordsOf

function inOrder pWords
   -- (as every engine sorts plain text but macOS's, whose words can be Unicode)
   set the caseSensitive to true
   sort lines of pWords by toLower(each)
   return pWords
end inOrder

command checkTheRows
   local tDocs, tFile, tIndex, tRows, tWords
   put $OXTB7_TOOLSET & "/../Documentation" into tDocs
   put url ("binfile:" & tDocs & "/dict.rows") into tFile
   put url ("binfile:" & tDocs & "/dict.index") into tIndex
   check "dict.rows is there, with the size of the dict.index beside it", \
         the number of bytes in tIndex > 0 and line 1 of tFile is the number of bytes in tIndex
   freshLibrary tDocs
   put revDocumentationDictionaryRows() into tRows
   check "the library gives its" && the number of lines of tRows && "lines", tRows is not empty and tRows is line 2 to -1 of tFile & return
   put arrayDecode(tIndex) into tIndex
   check "they are the entries of the index, each once", the number of elements of tIndex > 2000 and sorted(tRows) is sorted(linesOf(tIndex))
   put keywordsOf(tRows) into tWords
   check "in the order of their keywords", tWords is inOrder(tWords)
end checkTheRows

-- A folder with a small index of its own, with and without lines that
-- belong to it. Those say something else than the index, to tell which of
-- the two answers
command checkTheFallback
   local tIndex, tBytes, tWork
   put specialFolderPath("temporary") & "/oxtb7-dict-rows-" & the milliseconds into tWork
   create folder tWork
   put "beta" into tIndex[1]["Keyword"]
   put 12 into tIndex[1]["ID"]
   put "function" into tIndex[1]["Type"]
   put "beta(a," & tab & "b)" & return & "beta(a)" into tIndex[1]["Syntax"]
   put "alpha" into tIndex[2]["Keyword"]
   put 11 into tIndex[2]["ID"]
   put "command" into tIndex[2]["Type"]
   put "A library" into tIndex[2]["Library"]
   put arrayEncode(tIndex) into tBytes
   put tBytes into url ("binfile:" & tWork & "/dict.index")
   
   freshLibrary tWork
   checkSmallRows "with no lines, they are made from the index"
   
   put the number of bytes in tBytes & return & "21" & tab & "alpha" & return into url ("binfile:" & tWork & "/dict.rows")
   freshLibrary tWork
   check "with the index's own lines, those are given", revDocumentationDictionaryRows() is "21" & tab & "alpha" & return
   
   put the number of bytes in tBytes + 1 & return & "21" & tab & "alpha" & return into url ("binfile:" & tWork & "/dict.rows")
   freshLibrary tWork
   checkSmallRows "with the lines of another index, they are made from the index"
   
   delete file (tWork & "/dict.index")
   delete file (tWork & "/dict.rows")
   delete folder tWork
end checkTheFallback

command checkSmallRows pWhat
   local tRows
   put revDocumentationDictionaryRows() into tRows
   set the itemDelimiter to tab
   check pWhat, the number of lines of tRows is 2 and item 1 to 4 of line 1 of tRows is "11" & tab & "alpha" & tab & "command" & tab \
         and item 12 of line 1 of tRows is "A library" \
         and item 1 to 4 of line 2 of tRows is "12" & tab & "beta" & tab & "function" & tab & "beta(a, b) beta(a)"
end checkSmallRows

-- a branch as the Dictionary gives them to its tree
function aBranch pDepth, pLabel, pInfo
   return urlEncode(pDepth & return & "false" & return & pLabel & return & 0 & return & pInfo) & return
end aBranch

-- the tree's branches that are to be seen, by their labels from the top,
-- and all that it has
function branchesOf pTree, pAll
   local tGroup, tNumber, tBranches
   repeat with tNumber = 1 to the number of groups of pTree
      put the long id of group tNumber of pTree into tGroup
      if the cBranch of tGroup is not true then next repeat
      if pAll is not true and the visible of tGroup is not true then next repeat
      put the top of tGroup & tab & the text of field "Label" of tGroup & return after tBranches
   end repeat
   sort lines of tBranches numeric by word 1 of each
   set the itemDelimiter to tab
   get empty
   repeat for each line tGroup in tBranches
      put item 2 of tGroup & comma after it
   end repeat
   return char 1 to -2 of it
end branchesOf

-- the id of the branch with this label
function branchOf pTree, pLabel
   local tNumber
   repeat with tNumber = 1 to the number of groups of pTree
      if the cBranch of group tNumber of pTree is true and the text of field "Label" of group tNumber of pTree is pLabel then
         return the id of group tNumber of pTree
      end if
   end repeat
   return empty
end branchOf

command checkTheTree
   local tTree, tBranches, tOther, tState, tOpen, tAnimals, tDog
   lock messages
   get the name of stack ($OXTB7_TOOLSET & "/palettes/revdictionary.rev")
   unlock messages
   -- (the window is not open: what the tree tells it is noted, no more)
   set the script of stack "revDictionary" to "command setFilter pFilter" & return & "set the cTold of me to pFilter" & return & "end setFilter"
   put the long id of group "Tree" of card "Index" of stack "revDictionary" into tTree
   put aBranch(0, "All", "all") & aBranch(0, "Animals", "Animal Category") & aBranch(1, "Cat", "Cat animal") & \
         aBranch(1, "Dog", "Dog animal") & aBranch(0, "Plants", "Plant Category") & aBranch(1, "Oak", "Oak plant") into tBranches
   
   dispatch "openTree" to tTree with tBranches, empty
   check "the tree shows the branches that are at its top", branchesOf(tTree) is "All,Animals,Plants"
   check "and has made no others", branchesOf(tTree, true) is "All,Animals,Plants"
   dispatch "getTreeState" to tTree
   put the result into tState
   check "its state is the branch chosen and whether each is open", the number of lines of tState is 7 and line 1 of tState is word 1 of line 2 of tState \
         and tState contains tab & "false" and not (tState contains tab & "true")
   
   put branchOf(tTree, "Animals") into tAnimals
   dispatch "openTree" to tTree with tBranches, tState
   check "opened again, it has kept them", tAnimals is not empty and branchOf(tTree, "Animals") is tAnimals and branchesOf(tTree) is "All,Animals,Plants"
   
   -- Animals was open when the Dictionary was closed, and Dog chosen
   put tState into tOpen
   put line 5 of tState into line 1 of tOpen
   delete word 2 of line 1 of tOpen
   put word 1 of line 1 of tOpen into line 1 of tOpen
   put word 1 of line 3 of tOpen & tab & "true" into line 3 of tOpen
   dispatch "openTree" to tTree with tBranches, tOpen
   check "opened with a branch open, it shows what is in it", branchesOf(tTree) is "All,Animals,Cat,Dog,Plants"
   check "and has made that alone", branchesOf(tTree, true) is "All,Animals,Cat,Dog,Plants"
   put branchOf(tTree, "Dog") into tDog
   check "with the branch chosen that was", the cHilite of group id tDog of tTree is true \
         and item 2 of the loc of image "highlightBranch" of tTree is item 2 of the loc of group id tDog of tTree
   check "and the list is told of it", the cTold of stack "revDictionary" is "Dog animal"
   dispatch "getTreeState" to tTree
   check "and that is its state", the result is tOpen
   dispatch "openTree" to tTree with tBranches, tOpen
   check "opened again, it has kept them all", tDog is not empty and branchOf(tTree, "Dog") is tDog and branchesOf(tTree) is "All,Animals,Cat,Dog,Plants"
   
   dispatch "openTree" to tTree with tBranches, tState
   check "opened with the branch closed, it hides them", branchesOf(tTree) is "All,Animals,Plants"
   
   put aBranch(0, "All", "all") & aBranch(0, "Stones", "Stone Category") into tOther
   dispatch "openTree" to tTree with tOther, empty
   check "with other branches, it has those alone", branchesOf(tTree, true) is "All,Stones"
   lock messages
   delete stack "revDictionary"
   unlock messages
end checkTheTree

-- The Dictionary's settings are saved as it closes. With neither window
-- open there is nothing to ask them, and nothing is read
command checkThePreferences
   local tScript, tHandler, tStack
   freshLibrary $OXTB7_TOOLSET & "/../Documentation"
   put the script of stack "revDocumentationLibrary" into tScript
   repeat for each item tStack in "revDictionary,revResourceCenter"
      put "is" && tStack && "asked whether it is minimised only while it is open" into tHandler
      check tHandler, tScript contains "stackIsIconic(" & quote & tStack & quote & ")" \
            and not (tScript contains "the iconic of stack" && quote & tStack & quote)
   end repeat
   put char offset("private function stackIsIconic", tScript) to -1 of tScript into tScript
   put char 1 to (offset("end stackIsIconic", tScript) + 16) of tScript into tScript
   lock messages
   create invisible stack "oxtb7IconicTest"
   set the script of stack "oxtb7IconicTest" to tScript
   unlock messages
   check "a stack that is nowhere is not minimised", value("stackIsIconic(" & quote & "oxtb7NoSuchStack" & quote & ")", stack "oxtb7IconicTest") is false
   check "nor is one that is open", value("stackIsIconic(" & quote & "oxtb7IconicTest" & quote & ")", stack "oxtb7IconicTest") is false
end checkThePreferences
