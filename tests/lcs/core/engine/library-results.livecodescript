script "CoreEngineLibraryResults"
/*
The answers of the functions that the bundled libraries stand behind, as
7.4.5 gave them. A library is brought to a newer release only if these
stay as they are: a script can keep what compress gave it, and a pattern
that matched must go on matching the same way.

Every value here was recorded on 7.4.5 (Linux x86_64) before zlib went
from 1.2.8 to 1.3.2 and PCRE from 8.33 to 8.45.
*/

private function __TextToCompress
   local tData
   put "The quick brown fox jumps over the lazy dog. " into tData
   repeat 9
      put tData & tData after tData
      put numToByte(the number of bytes in tData mod 251) after tData
      if the number of bytes in tData > 400000 then exit repeat
   end repeat
   return tData
end __TextToCompress

on TestCompressGivesTheBytesItGave
   local tData, tLine, tSize, tPart, tPacked
   put __TextToCompress() into tData
   repeat for each line tLine in "0 20 cCkGbCesb17xjWYNV0GXmg==" & return & \
         "1 21 JbVkzvOKnwMGH/R8vUl/+w==" & return & \
         "7 27 hK1wMALbiBvOlI9lUwMzAQ==" & return & \
         "100 67 tdQOdCJT4/3WUOGYa5smwA==" & return & \
         "1000 83 LRfjKBcfsxFwD+J4pwad/w==" & return & \
         "65536 661 FQTXTDLq+kuMLxl+rJ8XAw==" & return & \
         "300000 2607 5/aAHIivaqjJyDDhjgbKqQ=="
      put word 1 of tLine into tSize
      put byte 1 to tSize of tData into tPart
      put compress(tPart) into tPacked
      TestAssert "compress of" && tSize && "bytes is" && word 2 of tLine && "bytes long", \
            the number of bytes in tPacked is word 2 of tLine
      TestAssert "compress of" && tSize && "bytes gives the bytes 7.4.5 gave", \
            base64Encode(md5Digest(tPacked)) is word 3 of tLine
      TestAssert "decompress gives the" && tSize && "bytes back", decompress(tPacked) is tPart
   end repeat
end TestCompressGivesTheBytesItGave

on TestCompressOfBytesWithNoPattern
   local tData, tI, tPacked
   repeat with tI = 1 to 50000
      put numToByte((tI * 7919 + tI div 13) mod 256) after tData
   end repeat
   put compress(tData) into tPacked
   TestAssert "its length", the number of bytes in tPacked is 734
   TestAssert "its bytes", base64Encode(md5Digest(tPacked)) is "PgOuM+BaxOVG1+9ppj+ImA=="
   TestAssert "and back", decompress(tPacked) is tData
end TestCompressOfBytesWithNoPattern

private command __Match pPattern, pString, pMatched, pFirst, pSecond, pReplaced
   local tA, tB, tGot
   put matchText(pString, pPattern, tA, tB) into tGot
   TestAssert "matchText of the pattern" && pPattern, tGot is pMatched and tA is pFirst and tB is pSecond
   TestAssert "replaceText with the pattern" && pPattern, replaceText(pString, pPattern, "<>") is pReplaced
end __Match

on TestPatternsMatchAsTheyDid
   local tA, tB
   __Match "(\d{1,3})\.(\d{1,3})", "ip 192.168.1.1", true, "192", "168", "ip <>.<>"
   __Match "(?<=a)b", "ab cb", true, empty, empty, "a<> cb"
   __Match "\p{Lu}\p{Ll}+", "the Word", true, empty, empty, "the <>"
   __Match "\Qa.b\E", "a.b axb", true, empty, empty, "<> axb"
   __Match "(?|(a)|(b))", "b", true, "b", empty, "<>"
   __Match "a++b", "aaab", true, empty, empty, "<>"
   __Match "(?<year>\d{4})-(?<mon>\d\d)", "on 2026-12-23", true, "2026", "12", "on <>-23"
   __Match "(a)\1", "aa", true, "a", empty, "<>"
   -- (a pattern that takes too many steps is no match, not a hang)
   __Match "^(a+)+$", "aaaaaaaaaaaaaaaaaaaaaaaaaaab", false, empty, empty, "aaaaaaaaaaaaaaaaaaaaaaaaaaab"
   TestAssert "matchChunk gives the places", matchChunk("ip 192.168.1.1", "(\d{1,3})\.(\d{1,3})", tA, tB) and tA is 4 and tB is 6
end TestPatternsMatchAsTheyDid

on TestPatternsThatAreRefusedStillAre
   local tPattern, tErr, tA
   repeat for each item tPattern in "(,[a-,\x{1F600},(*UTF8)a,\N{U+0041}"
      put empty into tErr
      try
         get matchText("abc", tPattern, tA)
      catch tErr
      end try
      TestAssert "matchText refuses" && tPattern, item 1 of line 1 of tErr is 301
      put empty into tErr
      try
         get replaceText("abc", tPattern, "x")
      catch tErr
      end try
      TestAssert "replaceText refuses" && tPattern, item 1 of line 1 of tErr is 501
   end repeat
end TestPatternsThatAreRefusedStillAre

on TestFilterWithPatterns
   local tLines, tGot
   put "apple" & return & "Banana" & return & "cherry pie" & return & "date 42" into tLines
   filter tLines with regex pattern "^[a-c]" into tGot
   TestAssert "a class, case ignored", tGot is "apple" & return & "Banana" & return & "cherry pie"
   filter tLines with regex pattern "\d+$" into tGot
   TestAssert "digits at the end", tGot is "date 42"
   filter tLines with regex pattern "\bpie\b" into tGot
   TestAssert "a whole word", tGot is "cherry pie"
end TestFilterWithPatterns
