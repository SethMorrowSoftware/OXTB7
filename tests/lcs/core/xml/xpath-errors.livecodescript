script "CoreXmlXPathErrors"
/*
An XPath expression that cannot be read or evaluated (a bracket left open,
a prefix that was never declared) gives revXML's error text. On 7.4.5 it
crashed the engine: the external gave no answer at all and the engine read
it through a null pointer.

revxml is looked for beside the engine, where a build leaves it; where it
is not, the tests are skipped.
*/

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

on TestAnXPathThatCannotBeReadGivesAnError
   local tTree, tExpression
   if not __HaveRevXml() then
      TestSkip "XPath errors", "no revxml beside this engine"
      exit TestAnXPathThatCannotBeReadGivesAnError
   end if
   put revCreateXMLTree("<r><a id='1'>one</a><a id='2'>two</a></r>", true, true, false) into tTree
   TestAssert "the tree is made", tTree is an integer
   repeat for each line tExpression in "//*[" & return & "//p:a" & return & "((" & return & "//a[@id=" & return & "nosuchfunction()"
      TestAssert "revXMLEvaluateXPath of" && tExpression && "gives the error", \
            revXMLEvaluateXPath(tTree, tExpression) is "xmlerr, can't resolve xpath"
      TestAssert "revXMLDataFromXPathQuery of" && tExpression && "gives the error", \
            revXMLDataFromXPathQuery(tTree, tExpression) is "xmlerr, can't resolve xpath"
   end repeat
   TestAssert "an expression that can be read still gives its nodes", \
         revXMLEvaluateXPath(tTree, "//a[@id='2']") is "/r/a[2]" & return
   TestAssert "and its data", revXMLDataFromXPathQuery(tTree, "//a[@id='2']") is "two" & return & return
   revDeleteXMLTree tTree
end TestAnXPathThatCannotBeReadGivesAnError
