script "CoreXmlRevXmlResults"
/*
What revXML and its XSLT functions give for the same documents, so that a
newer libxml2 or libxslt underneath cannot change it unseen. Every value
here is what OXTB7 7.4.5 gave with libxml2 2.9.1 and libxslt 1.1.28, bar
the two tests that say otherwise.

revxml is looked for beside the engine, where a build leaves it; where it
is not, the tests are skipped.
*/

local sMessages

private function __Extension
   switch the platform
      case "MacOS"
         return "bundle"
      case "Win32"
         return "dll"
   end switch
   return "so"
end __Extension

private function __HaveRevXml
   local tExternal
   if there is a stack "revxml External" then return the externalFunctions of stack "revxml External" is not empty
   put specialFolderPath("engine") & "/revxml." & __Extension() into tExternal
   if there is not a file tExternal and there is not a folder tExternal then return false
   set the externals of the templateStack to tExternal
   create invisible stack "revxml External"
   set the externals of the templateStack to empty
   start using stack "revxml External"
   return the externalFunctions of stack "revxml External" is not empty
end __HaveRevXml

private function __Simple
   return "<root a=" & quote & "1" & quote && "b=" & quote & "two" & quote & "><child id=" & quote & "c1" & quote & \
         ">text</child><child id=" & quote & "c2" & quote & "><sub>deep &amp; &lt;escaped&gt;</sub></child><empty/></root>"
end __Simple

on TestATreeReadsAsBefore
   local tTree, tDeclaration
   if not __HaveRevXml() then
      TestSkip "revXML results", "no revxml beside this engine"
      exit TestATreeReadsAsBefore
   end if
   put "<?xml version=" & quote & "1.0" & quote & "?>" & return into tDeclaration
   put revCreateXMLTree(__Simple(), true, true, false) into tTree
   TestAssert "the tree is made", tTree is an integer
   TestAssert "the root node", revXMLRootNode(tTree) is "root"
   TestAssert "the whole text", revXMLText(tTree) is tDeclaration & __Simple() & return
   TestAssert "the text of a node", revXMLText(tTree, "/root/child[2]") is \
         "<child id=" & quote & "c2" & quote & "><sub>deep &amp; &lt;escaped&gt;</sub></child>"
   TestAssert "the tree", revXMLTree(tTree, "/", return, space, true, -1) is \
         "root[1]" & return & " child[1]" & return & " child[2]" & return & "  sub[1]" & return & " empty[1]"
   TestAssert "the child names", revXMLChildNames(tTree, "/root", comma, empty, true) is "child[1],child[2],empty[1]"
   TestAssert "the number of children", revXMLNumberOfChildren(tTree, "/root", "child", 1) is 2
   TestAssert "an attribute", revXMLAttribute(tTree, "/root", "b") is "two"
   TestAssert "the attributes", revXMLAttributes(tTree, "/root", "=", comma) is "a=1,b=two"
   TestAssert "an attribute that is not there", revXMLAttribute(tTree, "/root", "none") is "xmlerr, can't find attribute"
   TestAssert "the contents of a node", revXMLNodeContents(tTree, "/root/child[2]/sub") is "deep & <escaped>"
   TestAssert "a node that is not there", revXMLNodeContents(tTree, "/root/nothing") is "xmlerr, can't find element"
   TestAssert "the first child", revXMLFirstChild(tTree, "/root") is "/root/child[1]"
   TestAssert "the next sibling", revXMLNextSibling(tTree, "/root/child[1]") is "/root/child[2]"
   TestAssert "the parent", revXMLParent(tTree, "/root/child[2]/sub") is "/root/child[2]"
   TestAssert "nodes by XPath", revXMLEvaluateXPath(tTree, "//child[@id='c2']/sub") is "/root/child[2]/sub" & return
   TestAssert "data by XPath", revXMLDataFromXPathQuery(tTree, "//child/@id") is "c1" & return & "c2" & return
   revDeleteXMLTree tTree
   TestAssert "a tree that is gone", revXMLRootNode(tTree) is "xmlerr, bad document id"
end TestATreeReadsAsBefore

on TestATreeIsChangedAsBefore
   local tTree
   if not __HaveRevXml() then
      TestSkip "revXML results", "no revxml beside this engine"
      exit TestATreeIsChangedAsBefore
   end if
   put revCreateXMLTree(__Simple(), true, true, false) into tTree
   revAddXMLNode tTree, "/root", "added", "new & <text>"
   TestAssert "adding a node gives its path", the result is "/root/added"
   revSetXMLAttribute tTree, "/root/added", "k", "v " & quote & "q" & quote & " <&>"
   TestAssert "an attribute set reads back", revXMLAttribute(tTree, "/root/added", "k") is "v " & quote & "q" & quote & " <&>"
   TestAssert "and is written escaped", revXMLText(tTree, "/root/added", true) is \
         "<added k=" & quote & "v &quot;q&quot; &lt;&amp;&gt;" & quote & ">new &amp; &lt;text&gt;</added>"
   revPutIntoXMLNode tTree, "/root/child[1]", "replaced"
   TestAssert "text put into a node", revXMLNodeContents(tTree, "/root/child[1]") is "replaced"
   revDeleteXMLNode tTree, "/root/empty"
   TestAssert "a deleted node is gone", revXMLChildNames(tTree, "/root", comma, empty, true) is "child[1],child[2],added[1]"
   revDeleteXMLTree tTree
end TestATreeIsChangedAsBefore

on TestSpecialCharactersAreWrittenAsBefore
   local tTree, tText
   if not __HaveRevXml() then
      TestSkip "revXML results", "no revxml beside this engine"
      exit TestSpecialCharactersAreWrittenAsBefore
   end if
   -- libxml2 2.15 by itself writes the carriage return of the whole text
   -- as &#13; and the attribute of the node's text as UTF-8.
   put revCreateXMLTree("<r a='x&#13;y&#10;z&#9;w&#133;'>p&#13;q&#10;r&#9;s&#xe9;t</r>", true, true, false) into tTree
   TestAssert "the tree is made", tTree is an integer
   put revXMLText(tTree) into tText
   TestAssert "the whole text writes a carriage return in hexadecimal and other characters as references", \
         line 2 to -1 of tText is "<r a=" & quote & "x&#13;y&#10;z&#9;w&#x85;" & quote & ">p&#xD;q" & return & "r" & tab & "s&#xE9;t</r>"
   put revXMLText(tTree, "/r", true) into tText
   TestAssert "the text of a node writes an attribute's characters as references", \
         tText begins with "<r a=" & quote & "x&#13;y&#10;z&#9;w&#x85;" & quote & ">p&#13;q" & return & "r" & tab & "s"
   TestAssert "the contents keep the carriage return", \
         revXMLNodeContents(tTree, "/r") begins with "p" & numToChar(13) & "q" & return & "r" & tab & "s"
   revDeleteXMLTree tTree
end TestSpecialCharactersAreWrittenAsBefore

on TestABrokenDocumentIsRefusedAsBefore
   local tTree, tBroken
   if not __HaveRevXml() then
      TestSkip "revXML results", "no revxml beside this engine"
      exit TestABrokenDocumentIsRefusedAsBefore
   end if
   repeat for each line tBroken in "<r><a></r>" & return & "<r a=1/>" & return & "<r>" & return & "not xml" & return & "<a/><b/>"
      put revCreateXMLTree(tBroken, true, true, false) into tTree
      TestAssert "a broken document is refused:" && tBroken, line 1 of tTree is "xmlerr, can't parse xml"
      TestAssert "with a reason on the next line:" && tBroken, line 2 of tTree is not empty
   end repeat
   put revCreateXMLTree("<r><a>kept</a><b></r>", false, true, false) into tTree
   TestAssert "a broken document is read when it need not be well formed", tTree is an integer
   TestAssert "up to where it breaks", revXMLNodeContents(tTree, "/r/a") is "kept"
   revDeleteXMLTree tTree
end TestABrokenDocumentIsRefusedAsBefore

on TestAParseSendsItsMessagesAsBefore
   local tTree
   if not __HaveRevXml() then
      TestSkip "revXML results", "no revxml beside this engine"
      exit TestAParseSendsItsMessagesAsBefore
   end if
   insert the script of me into back
   put empty into sMessages
   put revCreateXMLTree("<!DOCTYPE r [<!ENTITY e 'ent'>]><r a='1'><b>one</b>&e;<c/><![CDATA[<raw>]]></r>", true, false, true) into tTree
   remove the script of me from back
   TestAssert "no tree is made", tTree is 0
   TestAssert "the messages of a parse", sMessages is \
         "startTree|start r a,1|start b |data one|end b|data ent|start c |end c|data <raw>|end r|endTree|"
end TestAParseSendsItsMessagesAsBefore

on revXMLStartTree
   put "startTree|" after sMessages
end revXMLStartTree

on revXMLEndTree
   put "endTree|" after sMessages
end revXMLEndTree

on revStartXMLNode pName, pAttributes
   put "start" && pName && pAttributes & "|" after sMessages
end revStartXMLNode

on revEndXMLNode pName
   put "end" && pName & "|" after sMessages
end revEndXMLNode

on revStartXMLData pData
   put "data" && pData & "|" after sMessages
end revStartXMLData

on TestAStylesheetGivesTheSameDocument
   local tTree, tSheet, tStyle, tWanted
   if not __HaveRevXml() then
      TestSkip "revXML results", "no revxml beside this engine"
      exit TestAStylesheetGivesTheSameDocument
   end if
   put "<?xml version='1.0'?><xsl:stylesheet version='1.0' xmlns:xsl='http://www.w3.org/1999/XSL/Transform'>" & \
         "<xsl:output method='xml' indent='yes'/><xsl:param name='p' select=" & quote & "'none'" & quote & "/><xsl:template match='/'><out count='{count(//child)}' p='{$p}'>" & \
         "<xsl:for-each select='//child'><xsl:sort select='@id' order='descending'/>" & \
         "<item id='{@id}'><xsl:value-of select='normalize-space(.)'/></item></xsl:for-each>" & \
         "<n><xsl:value-of select=" & quote & "format-number(1234.5678,'#,##0.00')" & quote & "/></n>" & \
         "<s><xsl:value-of select=" & quote & "translate('abc','abc','XYZ')" & quote & "/></s></out></xsl:template></xsl:stylesheet>" into tStyle
   put revCreateXMLTree(__Simple(), true, true, false) into tTree
   -- a stylesheet is loaded from the tree of its document
   put xsltLoadStylesheet(revCreateXMLTree(tStyle, true, true, false)) into tSheet
   TestAssert "the stylesheet loads", tSheet is an integer
   put "<?xml version=" & quote & "1.0" & quote & "?>" & return & \
         "<out count=" & quote & "2" & quote && "p=" & quote & "none" & quote & ">" & return & \
         "  <item id=" & quote & "c2" & quote & ">deep &amp; &lt;escaped&gt;</item>" & return & \
         "  <item id=" & quote & "c1" & quote & ">text</item>" & return & \
         "  <n>1,234.57</n>" & return & \
         "  <s>XYZ</s>" & return & \
         "</out>" & return into tWanted
   TestAssert "the result of the stylesheet", xsltApplyStylesheet(tTree, tSheet) is tWanted
   TestAssert "a parameter list is taken and not used, as before", xsltApplyStylesheet(tTree, tSheet, "p='given'") is tWanted
   revDeleteXMLTree tTree
end TestAStylesheetGivesTheSameDocument

on TestAStylesheetFromATreeIsFreedOnce
   local tTree, tStyleTree, tSheet, tResult
   if not __HaveRevXml() then
      TestSkip "revXML results", "no revxml beside this engine"
      exit TestAStylesheetFromATreeIsFreedOnce
   end if
   -- 7.4.5 gave the stylesheet the tree's own document: deleting both, or
   -- quitting, freed it twice ("double free or corruption", and the
   -- engine stopped).
   put revCreateXMLTree("<xsl:stylesheet version='1.0' xmlns:xsl='http://www.w3.org/1999/XSL/Transform'>" & \
         "<xsl:output method='text'/><xsl:template match='/'><xsl:value-of select='count(//a)'/></xsl:template></xsl:stylesheet>", true, true, false) into tStyleTree
   put xsltLoadStylesheet(tStyleTree) into tSheet
   TestAssert "the stylesheet loads", tSheet is an integer
   revDeleteXMLTree tStyleTree
   put revCreateXMLTree("<r><a/><a/><a/></r>", true, true, false) into tTree
   repeat 20 times
      put xsltApplyStylesheet(tTree, tSheet) into tResult
   end repeat
   TestAssert "it works after the tree it came from is deleted", tResult is 3
   revDeleteXMLTree tSheet
   revDeleteXMLTree tTree
   put revCreateXMLTree("<r><a/></r>", true, true, false) into tTree
   TestAssert "and trees are made and read after it is deleted", revXMLRootNode(tTree) is "r"
   revDeleteAllXMLTrees
   TestAssert "deleting every tree leaves none", revXMLTrees() is empty
end TestAStylesheetFromATreeIsFreedOnce

on TestALongXPathResultIsWhole
   local tTree, tDoc, tCount, tWanted, tData, i
   if not __HaveRevXml() then
      TestSkip "revXML results", "no revxml beside this engine"
      exit TestALongXPathResultIsWhole
   end if
   -- 7.4.5 doubled the result's buffer without counting the delimiter and
   -- the end of the text, and wrote past it where a result filled it:
   -- "buffer overflow detected", and the engine stopped.
   repeat for each item tCount in "100,679,680,681,682,683,684,1365,1366,1367,2730,2731,2732,5000"
      put "<r>" into tDoc
      put empty into tWanted
      put empty into tData
      repeat with i = 1 to tCount
         put "<n>" & i & "</n>" after tDoc
         put "/r/n[" & i & "]" & return after tWanted
         put i & return & return after tData
      end repeat
      put "</r>" after tDoc
      put revCreateXMLTree(tDoc, true, true, false) into tTree
      TestAssert "the paths of" && tCount && "nodes", revXMLEvaluateXPath(tTree, "//n") is tWanted
      TestAssert "the data of" && tCount && "nodes", revXMLDataFromXPathQuery(tTree, "//n") is tData
      revDeleteXMLTree tTree
   end repeat
end TestALongXPathResultIsWhole

private function __EntityDocument pEntitySize, pUses
   local tEntity, tRefs
   repeat pEntitySize times
      put "x" after tEntity
   end repeat
   repeat pUses times
      put "&e;" after tRefs
   end repeat
   return "<!DOCTYPE r [<!ENTITY e " & quote & tEntity & quote & ">]>" & return & "<r a=" & quote & tRefs & quote & "/>"
end __EntityDocument

private function __Parses pXml
   local tTree
   put revCreateXMLTree(pXml, true, true, false) into tTree
   if tTree is not an integer then return false
   revDeleteXMLTree tTree
   return true
end __Parses

on TestEntitiesExpandWithinALimit
   local tXml, tEntity, tTree, tBad, i
   if not __HaveRevXml() then
      TestSkip "revXML results", "no revxml beside this engine"
      exit TestEntitiesExpandWithinALimit
   end if
   -- New with libxml2 2.15: past the first 1,000,000 bytes, a document's
   -- entities may expand to 1000 times what has been read of it. 7.4.5 had
   -- no limit, and a few kilobytes of nested entities took all the memory
   -- there was. A script can ask for less.
   TestAssert "the limit is 1000 times until a script sets it", revXMLMaxEntityAmplification() is 1000
   -- 5000 bytes used 300 times: 1.5 MB from about 6 KB
   put __EntityDocument(5000, 300) into tXml
   TestAssert "a large entity used many times is read, as before", __Parses(tXml)
   revXMLSetMaxEntityAmplification 100
   TestAssert "setting the limit leaves the result empty", the result is empty
   TestAssert "the limit reads back", revXMLMaxEntityAmplification() is 100
   put revCreateXMLTree(tXml, true, true, false) into tTree
   TestAssert "a document past a stricter limit is refused", line 1 of tTree is "xmlerr, can't parse xml"
   TestAssert "and the reason names the limit", tTree contains "amplification"
   revXMLSetMaxEntityAmplification 1
   TestAssert "a small document is read at the strictest limit", __Parses(__EntityDocument(2000, 100))
   repeat for each item tBad in "0,1001,-5,5.5,abc,,1e3,99999999"
      revXMLSetMaxEntityAmplification tBad
      TestAssert "a limit of" && quote & tBad & quote && "is refused", the result begins with "xmlerr"
   end repeat
   TestAssert "and the limit stays as it was", revXMLMaxEntityAmplification() is 1
   revXMLSetMaxEntityAmplification 1000
   TestAssert "at 1000 the large entity is read again", __Parses(tXml)
   -- each entity uses the one before ten times: 3 bytes become 3,000,000,000
   put "<!DOCTYPE r [<!ENTITY a0 " & quote & "lol" & quote & ">" into tXml
   repeat with i = 1 to 9
      put "<!ENTITY a" & i && quote into tEntity
      repeat 10 times
         put "&a" & (i - 1) & ";" after tEntity
      end repeat
      put tEntity & quote & ">" after tXml
   end repeat
   put "]>" & return & "<r a=" & quote & "&a9;" & quote & "/>" after tXml
   TestAssert "nine levels of nested entities are refused", not __Parses(tXml)
end TestEntitiesExpandWithinALimit

on TestAnEntityInsideAnEntityIsSentEachTime
   local tTree
   if not __HaveRevXml() then
      TestSkip "revXML results", "no revxml beside this engine"
      exit TestAnEntityInsideAnEntityIsSentEachTime
   end if
   -- 7.4.5 sent the text of an entity that uses another entity only the
   -- first time the document used it: "x,y,x" here, and "p,x,x,q" below.
   insert the script of me into back
   put empty into sMessages
   put revCreateXMLTree("<!DOCTYPE r [<!ENTITY a 'x'><!ENTITY b '&a;y&a;'>]><r>&b;&b;</r>", true, false, true) into tTree
   TestAssert "an entity that uses another, used twice", sMessages is \
         "startTree|start r |data x|data y|data x|data x|data y|data x|end r|endTree|"
   put empty into sMessages
   put revCreateXMLTree("<!DOCTYPE r [<!ENTITY a 'x'><!ENTITY b '&a;&a;'><!ENTITY c '&b;&b;'>]><r>p&c;q&c;</r>", true, false, true) into tTree
   remove the script of me from back
   TestAssert "three levels of entities, used twice", sMessages is \
         "startTree|start r |data p|data x|data x|data x|data x|data q|data x|data x|data x|data x|end r|endTree|"
end TestAnEntityInsideAnEntityIsSentEachTime
