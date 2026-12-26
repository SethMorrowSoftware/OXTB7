script "CoreDatabaseFailedConnections"
/*
A program may try to connect again and again while its server is away, so a
connection that fails must give back all the memory it took. The client
libraries leave that to the driver: MariaDB Connector/C holds some 590 bytes
and libpq some 11,000 until the connection is closed, also when it could not
be made. (MySQL Connector/C 6.0, the driver's library until 7.4.5, held
nothing.)

No server is needed: nobody listens on port 1, and the system says so at
once. What the process holds is asked of Linux, in kilobytes, so the tests
run there only, where revdb and the driver are beside the engine, where a
build leaves them.
*/

local sHave

on TestMySQL
   -- 590 bytes each would be 11.8 MB
   __TestDriver "mysql", 20000
end TestMySQL

on TestPostgreSQL
   -- 11,000 bytes each would be 22 MB
   __TestDriver "postgresql", 2000
end TestPostgreSQL

private command __TestDriver pDriver, pTimes
   local tWhat, tBefore, tAfter
   put "the failed connections of" && pDriver && "keep no memory" into tWhat
   __Load pDriver, tWhat
   if not sHave then exit __TestDriver
   if $ASAN_OPTIONS is not empty then
      TestSkip tWhat, "AddressSanitizer holds on to freed memory"
      exit __TestDriver
   end if
   if __Resident() is not a number then
      TestSkip tWhat, "this system does not say what a process holds"
      exit __TestDriver
   end if
   -- the first ones load the driver and what it needs, which stays
   __FailToConnect pDriver, pTimes div 10
   put __Resident() into tBefore
   __FailToConnect pDriver, pTimes
   put __Resident() into tAfter
   TestAssert tWhat && "(" & tBefore && "KB, and after" && pTimes && "more" && tAfter && "KB)", \
         tAfter - tBefore < 4000
end __TestDriver

private command __FailToConnect pDriver, pTimes
   local tGot
   repeat pTimes
      put revOpenDatabase(pDriver, "127.0.0.1:1", "d", "u", "p") into tGot
   end repeat
   -- an error of the client library's, so the driver was there and asked
   if tGot is an integer or tGot is empty or tGot begins with "revdberr" then
      throw "revOpenDatabase gave (" & tGot & ")"
   end if
end __FailToConnect

-- Linux gives this file no length, so it is not read "until end"
private function __Resident
   local tStatus
   if the platform is not "Linux" then return empty
   open file "/proc/self/status" for binary read
   if the result is not empty then return empty
   read from file "/proc/self/status" for 4000
   put it into tStatus
   close file "/proc/self/status"
   filter tStatus with "VmRSS:*"
   return word 2 of tStatus
end __Resident

private function __Extension
   switch the platform
      case "MacOS"
         return "bundle"
      case "Win32"
         return "dll"
   end switch
   return "so"
end __Extension

-- (this runner calls no setup handler: each test loads what it needs)
private command __Load pDriver, pWhat
   local tFolder, tExternal, tDriver
   put false into sHave
   put specialFolderPath("engine") into tFolder
   put tFolder & "/revdb." & __Extension() into tExternal
   put tFolder & "/db" & pDriver & "." & __Extension() into tDriver
   if (there is a file tExternal or there is a folder tExternal) \
         and (there is a file tDriver or there is a folder tDriver) then
      set the externals of the templateStack to tExternal
      create invisible stack "revdb External"
      set the externals of the templateStack to empty
      start using stack "revdb External"
      if the externalFunctions of stack "revdb External" is not empty then
         revSetDatabaseDriverPath tFolder
         put true into sHave
      end if
   end if
   if not sHave then
      TestSkip pWhat, "no revdb and driver beside this engine"
   end if
end __Load
