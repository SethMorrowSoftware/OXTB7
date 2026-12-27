script "dictKeywords"
-- Makes ide/Tools/Documentation/dict.keywords from the Dictionary's index,
-- dict.index, with a 64-bit engine:
--
--    DICT=ide/Tools/Documentation oxtb7 -ui tools/ide_fixes/dict-keywords.livecodescript
--
-- Run it when dict.index has changed. tests/ide/dict-keywords.livecodescript
-- fails until then.
--
-- The Script Editor's documentation pane looks the word at the caret up in
-- this list (revDocumentationLookupKeyword, palettes/revdocumentationlibrary.rev).
-- Without it, it reads the whole index, an array of 2,380 entries, which took
-- a Raspberry Pi Zero over two seconds the first time the Script Editor opened.
--
-- The first line is dict.index's size: the library uses the list only while
-- that is the size of the index beside it. Each other line is a keyword, a
-- tab, and its entries, "id,type" with a "|" between two, in the order that
-- the library found them in the index (a 64-bit engine's: a 32-bit one goes
-- through an array's keys in another).

on startUp
   local tIndex, tLookup, tKey, tKeyword, tEntries, tKeywords, tOut
   put url ("binfile:" & $DICT & "/dict.index") into tIndex
   put the number of bytes in tIndex & return into tOut
   put arrayDecode(tIndex) into tIndex
   repeat for each key tKey in tIndex
      put tIndex[tKey]["Keyword"] into tKeyword
      if tLookup[tKeyword] is not empty then put "|" after tLookup[tKeyword]
      put tIndex[tKey]["ID"] & comma & tIndex[tKey]["Type"] after tLookup[tKeyword]
   end repeat
   put the keys of tLookup into tKeywords
   sort lines of tKeywords
   repeat for each line tKeyword in tKeywords
      put tKeyword & tab & tLookup[tKeyword] & return after tOut
   end repeat
   put tOut into url ("binfile:" & $DICT & "/dict.keywords")
   if the result is not empty then write "dict.keywords:" && the result & return to stderr
   quit
end startUp
