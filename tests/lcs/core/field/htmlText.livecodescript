script "CoreFieldHtmlText"
/*
Copyright (C) 2026 OXTB7 contributors.

This file is part of OXTB7.

OXTB7 is free software; you can redistribute it and/or modify it under
the terms of the GNU General Public License v3 as published by the Free
Software Foundation.

OXTB7 is distributed in the hope that it will be useful, but WITHOUT ANY
WARRANTY; without even the implied warranty of MERCHANTABILITY or
FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License
for more details.

You should have received a copy of the GNU General Public License
along with OXTB7.  If not see <http://www.gnu.org/licenses/>.  */

-- An emoji is one character, and takes two code units in the text. The htmlText
-- of a field had a wrong character behind each of them, made of the two code
-- units that follow: a field that was filled with its own htmlText changed.

local sEmoji

-- two empty fields
private command createFields
   put numToCodepoint(128512) into sEmoji
   if there is a stack "htmlTextTest" then delete stack "htmlTextTest"
   create invisible stack "htmlTextTest"
   set the defaultStack to "htmlTextTest"
   create field "one"
   create field "other"
end createFields

-- the htmlText of field "one", and field "other" filled with it has the same text
private command assertHtml pWhat, pHtml
   local tHtml

   put the htmlText of field "one" into tHtml
   TestAssert "the htmlText of" && pWhat, tHtml is pHtml
   if tHtml is not pHtml then TestDiagnostic tHtml
   set the htmlText of field "other" to tHtml
   TestAssert "the text of a field with that htmlText:" && pWhat, textEncode(the text of field "other", "UTF-16") is textEncode(the text of field "one", "UTF-16")
   TestAssert "and its htmlText:" && pWhat, the htmlText of field "other" is pHtml
end assertHtml

on TestHtmlTextOfEmoji
   createFields
   set the text of field "one" to sEmoji
   assertHtml "an emoji", "<p>&#128512;</p>"

   set the text of field "one" to sEmoji & "ab"
   assertHtml "an emoji before letters", "<p>&#128512;ab</p>"

   set the text of field "one" to "ab" & sEmoji
   assertHtml "an emoji behind letters", "<p>ab&#128512;</p>"

   set the text of field "one" to "a" & sEmoji & sEmoji & "b"
   assertHtml "two emoji between letters", "<p>a&#128512;&#128512;b</p>"

   set the text of field "one" to sEmoji & return & "a" & sEmoji & return & "b"
   assertHtml "three lines", "<p>&#128512;</p>" & return & "<p>a&#128512;</p>" & return & "<p>b</p>"
end TestHtmlTextOfEmoji

on TestHtmlTextWithoutEmoji
   createFields
   set the text of field "one" to "a <b> & c"
   assertHtml "signs", "<p>a &lt;b&gt; &amp; c</p>"

   set the text of field "one" to "caf" & numToCodepoint(233)
   assertHtml "an accent", "<p>caf&eacute;</p>"

   set the text of field "one" to numToCodepoint(20013) & "b" & numToCodepoint(65039)
   assertHtml "characters of one code unit", "<p>&#20013;b&#65039;</p>"
end TestHtmlTextWithoutEmoji

on TestHtmlTextOfStyledEmoji
   createFields
   set the text of field "one" to "abc" & sEmoji & "de"
   set the textStyle of char 4 of field "one" to "bold"
   assertHtml "a bold emoji", "<p>abc<b>&#128512;</b>de</p>"

   set the text of field "one" to "abc" & sEmoji & "de"
   set the textStyle of char 4 to 5 of field "one" to "italic"
   assertHtml "an italic emoji and a letter", "<p>abc<i>&#128512;d</i>e</p>"

   set the text of field "one" to "abc" & sEmoji & "de"
   set the textStyle of char 1 to 4 of field "one" to "italic"
   assertHtml "italic letters and an emoji", "<p><i>abc&#128512;</i>de</p>"

   set the text of field "one" to "abc"
   set the linkText of char 2 of field "one" to "x" & sEmoji & "y"
   TestAssert "an emoji in the linkText", the htmlText of field "one" is "<p>a<a name=" & quote & "x&#128512;y" & quote & ">b</a>c</p>"
end TestHtmlTextOfStyledEmoji

-- The two halves of an emoji can come in runs of their own
on TestHtmlTextOfHalves
   createFields
   set the htmlText of field "one" to "<p>a<b>&#55357;</b>&#56832;b</p>"
   assertHtml "an emoji with two styles", "<p>a<b>&#55357;</b>&#56832;b</p>"
end TestHtmlTextOfHalves
