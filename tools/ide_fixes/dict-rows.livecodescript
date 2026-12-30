script "dictRows"
-- Makes ide/Tools/Documentation/dict.rows from the Dictionary's index,
-- dict.index, with a 64-bit engine:
--
--    DICT=ide/Tools/Documentation oxtb7 -ui tools/ide_fixes/dict-rows.livecodescript
--
-- Run it when dict.index has changed. tests/ide/dictionary-opening.livecodescript
-- fails until then.
--
-- The Dictionary's list shows, sorts and searches these lines (dataStoreEnsure,
-- palettes/revdictionary.rev; revDocumentationDictionaryRows,
-- palettes/revdocumentationlibrary.rev). It made them from the index, an array
-- of 2,380 entries with 22 values each, every time the IDE had started.
--
-- The first line is dict.index's size: the library uses the list only while
-- that is the size of the index beside it. Each other line is an entry, its
-- columns with a tab between two, in revDocumentationDictionaryIndexColumns()'s
-- order, and the entries are sorted by their keywords, as the list opens.

on startUp
   local tIndex, tKeys, tKey, tColumns, tColumn, tValue, tOut
   put url ("binfile:" & $DICT & "/dict.index") into tIndex
   put the number of bytes in tIndex & return into tOut
   put arrayDecode(tIndex) into tIndex
   put "ID,Keyword,Type,Syntax,Synonyms,Platforms,Operating Systems,Security,Version,Date,Notes,Library," & \
         "Button,Field,Graphic,Scrollbar,Image,Player,Card,Stack,Group" into tColumns
   put the keys of tIndex into tKeys
   sort lines of tKeys by tIndex[each]["Keyword"]
   repeat for each line tKey in tKeys
      repeat for each item tColumn in tColumns
         put tIndex[tKey][tColumn] into tValue
         replace return with space in tValue
         replace tab with space in tValue
         put tValue & tab after tOut
      end repeat
      put return into the last char of tOut
   end repeat
   put tOut into url ("binfile:" & $DICT & "/dict.rows")
   if the result is not empty then write "dict.rows:" && the result & return to stderr
   quit
end startUp
