script "CoreZipRevZipResults"
/*
What revZip gives for the same archives, so that a newer libzip underneath
cannot change it unseen. The values are what OXTB7 7.4.5 gave with libzip
0.6.1, bar the tests that say otherwise.

revzip is looked for beside the engine, where a build leaves it; where it
is not, the tests are skipped.
*/

local sProgress

private function __Extension
   switch the platform
      case "MacOS"
         return "bundle"
      case "Win32"
         return "dll"
   end switch
   return "so"
end __Extension

private function __HaveRevZip
   local tExternal
   if there is a stack "revzip External" then return the externalCommands of stack "revzip External" is not empty
   put specialFolderPath("engine") & "/revzip." & __Extension() into tExternal
   if there is not a file tExternal and there is not a folder tExternal then return false
   set the externals of the templateStack to tExternal
   create invisible stack "revzip External"
   set the externals of the templateStack to empty
   start using stack "revzip External"
   return the externalCommands of stack "revzip External" is not empty
end __HaveRevZip

private function __Big
   local tBig
   repeat 20000 times
      put "0123456789abcdef-" after tBig
   end repeat
   return tBig
end __Big

-- An archive with five items, closed
private function __Made
   local tArchive, tData, tSource
   put the tempName & ".zip" into tArchive
   put the tempName into tSource
   put "file contents" & return into URL ("binfile:" & tSource)
   revZipOpenArchive tArchive, "write"
   put "hello data" into tData
   revZipAddItemWithData tArchive, "data.txt", "tData"
   revZipAddUncompressedItemWithData tArchive, "stored/data.txt", "tData"
   revZipAddItemWithFile tArchive, "file.txt", tSource
   put __Big() into tData
   revZipAddItemWithData tArchive, "big.txt", "tData"
   put empty into tData
   revZipAddItemWithData tArchive, "empty.txt", "tData"
   revZipCloseArchive tArchive
   delete file tSource
   return tArchive
end __Made

on TestAnArchiveIsMadeAndReadAsBefore
   local tArchive, tData, tSource, tOut
   if not __HaveRevZip() then
      TestSkip "revZip results", "no revzip beside this engine"
      exit TestAnArchiveIsMadeAndReadAsBefore
   end if
   put the tempName & ".zip" into tArchive
   put the tempName into tSource
   put "file contents" & return into URL ("binfile:" & tSource)
   revZipOpenArchive tArchive, "write"
   TestAssert "opening an archive to write leaves the result empty", the result is empty
   put "hello data" into tData
   revZipAddItemWithData tArchive, "data.txt", "tData"
   TestAssert "adding data", the result is empty
   revZipAddUncompressedItemWithData tArchive, "stored/data.txt", "tData"
   TestAssert "adding data uncompressed", the result is empty
   revZipAddItemWithFile tArchive, "file.txt", tSource
   TestAssert "adding a file", the result is empty
   revZipAddUncompressedItemWithFile tArchive, "stored/file.txt", tSource
   TestAssert "adding a file uncompressed", the result is empty
   revZipAddItemWithFile tArchive, "missing.txt", tSource & "-not-there"
   TestAssert "adding a file that is not there", the result is "ziperr,No such file"
   revZipAddItemWithData tArchive, "data.txt", "tData"
   TestAssert "adding a name twice", the result is "ziperr,File already exists"
   put __Big() into tData
   revZipAddItemWithData tArchive, "big.txt", "tData"
   put empty into tData
   revZipAddItemWithData tArchive, "empty.txt", "tData"
   TestAssert "adding nothing", the result is empty
   TestAssert "the items before the archive is closed", revZipEnumerateItems(tArchive) is \
         "data.txt" & return & "stored/data.txt" & return & "file.txt" & return & "stored/file.txt" & return & "big.txt" & return & "empty.txt" & return
   revZipCloseArchive tArchive
   TestAssert "closing writes the archive", the result is empty and there is a file tArchive
   TestAssert "no archive is open", revZipOpenArchives() is empty

   revZipOpenArchive tArchive, "read"
   TestAssert "opening it to read", the result is empty
   TestAssert "the open archives", revZipOpenArchives() is tArchive & return
   TestAssert "the items", revZipEnumerateItems(tArchive) is \
         "data.txt" & return & "stored/data.txt" & return & "file.txt" & return & "stored/file.txt" & return & "big.txt" & return & "empty.txt" & return
   TestAssert "an item's index, checksum and size", item 1 to 3 of revZipDescribeItem(tArchive, "data.txt") is "0,1221117320,10"
   TestAssert "a file's index, checksum and size", item 1 to 3 of revZipDescribeItem(tArchive, "stored/file.txt") is "3,1968142718,14"
   TestAssert "a large item is deflated", item 1 to 3 of revZipDescribeItem(tArchive, "big.txt") is "4,3332003468,340000" \
         and item 6 of revZipDescribeItem(tArchive, "big.txt") is "deflate"
   TestAssert "an uncompressed item is stored", item 6 of revZipDescribeItem(tArchive, "stored/file.txt") is "none"
   TestAssert "an item that is not there has no description", revZipDescribeItem(tArchive, "nothing") is empty
   put empty into tData
   revZipExtractItemToVariable tArchive, "data.txt", "tData"
   TestAssert "an item into a variable", the result is empty and tData is "hello data"
   revZipExtractItemToVariable tArchive, "big.txt", "tData"
   TestAssert "a large item into a variable", tData is __Big()
   revZipExtractItemToVariable tArchive, "empty.txt", "tData"
   TestAssert "an empty item into a variable", the result is empty and tData is empty
   revZipExtractItemToVariable tArchive, "nothing", "tData"
   TestAssert "an item that is not there", the result is "ziperr,file not found"
   put the tempName into tOut
   revZipExtractItemToFile tArchive, "file.txt", tOut
   TestAssert "an item into a file", the result is empty and URL ("binfile:" & tOut) is "file contents" & return
   revZipCloseArchive tArchive
   TestAssert "closing it", the result is empty
   revZipCloseArchive tArchive
   TestAssert "closing it twice", the result is "ziperr,archive not open"
   delete file tOut
   delete file tSource
   delete file tArchive
end TestAnArchiveIsMadeAndReadAsBefore

on TestAnArchiveIsChangedAsBefore
   local tArchive, tData
   if not __HaveRevZip() then
      TestSkip "revZip results", "no revzip beside this engine"
      exit TestAnArchiveIsChangedAsBefore
   end if
   put __Made() into tArchive
   revZipOpenArchive tArchive, "update"
   TestAssert "opening it to update", the result is empty
   put "replaced data" into tData
   revZipReplaceItemWithData tArchive, "data.txt", "tData"
   TestAssert "replacing an item", the result is empty
   revZipReplaceItemWithData tArchive, "nothing", "tData"
   TestAssert "replacing an item that is not there", the result is "ziperr,file not found"
   revZipRenameItem tArchive, "empty.txt", "renamed.txt"
   TestAssert "renaming an item", the result is empty
   revZipRenameItem tArchive, "nothing", "x.txt"
   TestAssert "renaming an item that is not there", the result is "ziperr,file not found"
   revZipRenameItem tArchive, "big.txt", "data.txt"
   TestAssert "renaming onto another item", the result is "ziperr,File already exists"
   revZipDeleteItem tArchive, "stored/data.txt"
   TestAssert "deleting an item", the result is empty
   revZipDeleteItem tArchive, "nothing"
   TestAssert "deleting an item that is not there", the result is "ziperr,file not found"
   revZipCloseArchive tArchive
   TestAssert "closing writes the changes", the result is empty
   revZipOpenArchive tArchive, "read"
   TestAssert "the items after the changes", revZipEnumerateItems(tArchive) is \
         "data.txt" & return & "file.txt" & return & "big.txt" & return & "renamed.txt" & return
   revZipExtractItemToVariable tArchive, "data.txt", "tData"
   TestAssert "the replaced item", tData is "replaced data"
   revZipExtractItemToVariable tArchive, "big.txt", "tData"
   TestAssert "an item that was left alone", tData is __Big()
   revZipCloseArchive tArchive
   delete file tArchive
end TestAnArchiveIsChangedAsBefore

on TestArchivesThatCannotBeOpenedSayWhyAsBefore
   local tFile, tData
   if not __HaveRevZip() then
      TestSkip "revZip results", "no revzip beside this engine"
      exit TestArchivesThatCannotBeOpenedSayWhyAsBefore
   end if
   put the tempName & ".zip" into tFile
   put "this is not a zip archive at all" & return & "not at all" into URL ("binfile:" & tFile)
   revZipOpenArchive tFile, "read"
   TestAssert "a file that is no archive", the result is "ziperr,Not a zip archive"
   TestAssert "is not open", revZipOpenArchives() is empty
   TestAssert "and has no items", revZipEnumerateItems(tFile) is empty
   revZipExtractItemToVariable tFile, "a", "tData"
   TestAssert "nor anything to extract", the result is "ziperr,archive not open"
   put empty into URL ("binfile:" & tFile)
   revZipOpenArchive tFile, "read"
   TestAssert "an empty file", the result is "ziperr,Not a zip archive"
   delete file tFile
   revZipOpenArchive tFile, "read"
   TestAssert "a file that is not there is refused", the result begins with "ziperr,"
   revZipOpenArchive tFile & "-no-folder/a.zip", "write"
   TestAssert "an archive in a folder that is not there", the result is "ziperr,Can't open file: No such file or directory"
   revZipOpenArchive tFile, "write"
   revZipCloseArchive tFile
   TestAssert "an archive with nothing added is not written", the result is empty and there is not a file tFile
end TestArchivesThatCannotBeOpenedSayWhyAsBefore

on revZipTestProgress pArchive, pItem, pType, pDone, pTotal
   put pItem & "," & pType & "," & pDone & "," & pTotal & ";" after sProgress
end revZipTestProgress

on TestProgressIsReportedAsBefore
   local tArchive, tData, tOut
   if not __HaveRevZip() then
      TestSkip "revZip results", "no revzip beside this engine"
      exit TestProgressIsReportedAsBefore
   end if
   insert the script of me into back
   put the tempName & ".zip" into tArchive
   revZipOpenArchive tArchive, "write"
   put "hello data" into tData
   revZipAddItemWithData tArchive, "data.txt", "tData"
   revZipAddUncompressedItemWithData tArchive, "stored.txt", "tData"
   put char 1 to 20000 of __Big() into tData
   revZipAddItemWithData tArchive, "big.txt", "tData"
   put empty into sProgress
   revZipSetProgressCallback "revZipTestProgress"
   revZipCloseArchive tArchive
   TestAssert "the progress of writing an archive", sProgress is \
         "data.txt,packing,0,10;data.txt,packing,10,10;stored.txt,packing,0,10;stored.txt,packing,10,10;" & \
         "big.txt,packing,0,20000;big.txt,packing,8192,20000;big.txt,packing,16384,20000;big.txt,packing,20000,20000;"
   revZipOpenArchive tArchive, "read"
   put empty into sProgress
   put the tempName into tOut
   revZipExtractItemToFile tArchive, "big.txt", tOut
   TestAssert "the progress of extracting to a file", sProgress is \
         "big.txt,unpacking,0,20000;big.txt,unpacking,8192,20000;big.txt,unpacking,16384,20000;big.txt,unpacking,20000,20000;"
   revZipSetProgressCallback empty
   revZipCloseArchive tArchive
   remove the script of me from back
   delete file tOut
   delete file tArchive
end TestProgressIsReportedAsBefore

on TestADamagedItemIsRefused
   local tArchive, tData, tBytes, tAt
   if not __HaveRevZip() then
      TestSkip "revZip results", "no revzip beside this engine"
      exit TestADamagedItemIsRefused
   end if
   -- New with libzip 1.12: an item whose bytes do not match its checksum
   -- is refused. 7.4.5 handed the damaged bytes over with an empty result.
   put the tempName & ".zip" into tArchive
   revZipOpenArchive tArchive, "write"
   put "the quick brown fox jumps over the lazy dog" into tData
   revZipAddUncompressedItemWithData tArchive, "fox.txt", "tData"
   revZipCloseArchive tArchive
   put URL ("binfile:" & tArchive) into tBytes
   put offset("quick", tBytes) into tAt
   TestAssert "the stored item's bytes are found in the archive", tAt > 0
   put "QUICK" into char tAt to tAt + 4 of tBytes
   put tBytes into URL ("binfile:" & tArchive)
   revZipOpenArchive tArchive, "read"
   put "untouched" into tData
   revZipExtractItemToVariable tArchive, "fox.txt", "tData"
   TestAssert "an item that does not match its checksum is refused", the result is "ziperr,CRC error"
   TestAssert "and the variable is left as it was", tData is "untouched"
   revZipCloseArchive tArchive
   delete file tArchive
end TestADamagedItemIsRefused

on TestAttributesAreKeptAndReadBack
   local tArchive
   if not __HaveRevZip() then
      TestSkip "revZip results", "no revzip beside this engine"
      exit TestAttributesAreKeptAndReadBack
   end if
   -- New with libzip 1.12: 7.4.5 read "0,0" for every item of an archive
   -- it had opened, whatever the archive said.
   put __Made() into tArchive
   revZipOpenArchive tArchive, "update"
   revZipSetItemAttributes tArchive, "big.txt", 3, 2175008768
   TestAssert "setting an item's attributes", the result is empty
   TestAssert "they read back at once", revZipGetItemAttributes(tArchive, "big.txt") is "3,2175008768"
   -- 7.4.5 threw "ziperr,Entry has been deleted" from the list after a delete
   revZipDeleteItem tArchive, "empty.txt"
   TestAssert "the items after a delete, before closing", revZipEnumerateItems(tArchive) is \
         "data.txt" & return & "stored/data.txt" & return & "file.txt" & return & "big.txt" & return
   revZipCloseArchive tArchive
   revZipOpenArchive tArchive, "read"
   TestAssert "and from the archive when it is opened again", revZipGetItemAttributes(tArchive, "big.txt") is "3,2175008768"
   revZipCloseArchive tArchive
   delete file tArchive
end TestAttributesAreKeptAndReadBack
