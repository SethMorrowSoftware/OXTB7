script "_defaultStackDeleted"
/*
Run by carried-fixes.livecodescript (TestDeletingTheDefaultStackWithNoWindowOpen)
in an engine of its own, with -ui: no stack window is open here, so when the
default stack is deleted there is no top stack to become the default.
7.4.5 ended on signal 11 at the first use of the default stack after it.
*/

on startup
   create stack "DefaultA"
   set the defaultStack to "DefaultA"
   delete stack "DefaultA"
   write "after delete:" && the defaultStack & return to stdout
   -- (the deleted stack's memory is given back between handlers)
   send "afterTheDelete" to me in 10 milliseconds
end startup

on afterTheDelete
   write "next:" && the defaultStack & return to stdout
   create stack "DefaultB"
   set the defaultStack to "DefaultB"
   write "now:" && the defaultStack & return to stdout
   quit 0
end afterTheDelete
