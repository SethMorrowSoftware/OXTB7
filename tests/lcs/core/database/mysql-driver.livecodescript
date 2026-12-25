script "CoreDatabaseMysqlDriver"
/*
The MySQL driver as a script sees it. Its client library was MySQL
Connector/C 6.0.0 until 7.4.5 and is MariaDB Connector/C 3.4.11 since
(thirdparty/libmysql/ORIGIN), and these tests ask of this one what the
other gave: every expected answer was recorded on 7.4.5 for Linux x86_64,
against MySQL 8.0 and MariaDB 10.11, but where a comment says what 7.4.5
did instead.

The first two need no server and run wherever revdb and the driver are
beside the engine, where a build leaves them. The others use the server
that the environment names, and are skipped without one:

   OXT_TEST_MYSQL_HOST        host:port
   OXT_TEST_MYSQL_DATABASE    a database that the user may make tables in
   OXT_TEST_MYSQL_USER, OXT_TEST_MYSQL_PASSWORD

It must offer TLS and allow LOAD DATA LOCAL. tools/ci/mysql_checks.py
starts such servers and runs the tests against each. Every table made here
begins with "oxt_" and is dropped first, so a run can follow a failed one.
*/

local sDb, sHave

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
private command __Load pWhat
   local tFolder, tExternal, tDriver
   put false into sHave
   put specialFolderPath("engine") into tFolder
   put tFolder & "/revdb." & __Extension() into tExternal
   put tFolder & "/dbmysql." & __Extension() into tDriver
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
      TestSkip pWhat, "no revdb and MySQL driver beside this engine"
   end if
end __Load

-- A connection to the server of the environment: its id, or the error text
private function __Connect pTLS, pTimeout, pReconnect, pPassword
   if pPassword is empty then put $OXT_TEST_MYSQL_PASSWORD into pPassword
   return revOpenDatabase("mysql", $OXT_TEST_MYSQL_HOST, $OXT_TEST_MYSQL_DATABASE, \
         $OXT_TEST_MYSQL_USER, pPassword, pTLS, , pTimeout, pReconnect)
end __Connect

private command __Open pWhat
   __Load pWhat
   if not sHave then exit __Open
   if $OXT_TEST_MYSQL_HOST is empty then
      TestSkip pWhat, "no server (OXT_TEST_MYSQL_HOST is not set)"
      put false into sHave
      exit __Open
   end if
   put __Connect() into sDb
   put sDb is an integer into sHave
   TestAssert "connects" && __Shown(sDb), sHave
end __Open

private command __Close
   if sHave then revCloseDatabase sDb
end __Close

-- An answer in a test's description, which is one line without a hash sign
private function __Shown pAnswer
   replace return with space in pAnswer
   replace tab with space in pAnswer
   replace numToChar(35) with "(hash)" in pAnswer
   return "(" & pAnswer & ")"
end __Shown

private command __Query pSql, pWanted
   local tGot
   put revDataFromQuery(tab, "|", sDb, pSql) into tGot
   replace tab with space in tGot
   TestAssert pSql && "gives" && __Shown(pWanted) & ":" && __Shown(tGot), tGot is pWanted
end __Query

private command __Execute pSql, pWanted
   revExecuteSQL sDb, pSql
   local tGot
   put the result into tGot
   TestAssert pSql && "gives" && __Shown(pWanted) & ":" && __Shown(tGot), tGot is pWanted
end __Execute

on TestNobodyListens
   __Load "nobody listens"
   if not sHave then exit TestNobodyListens
   local tGot
   put revOpenDatabase("mysql", "127.0.0.1:1", "d", "u", "p") into tGot
   -- (then the system's own number for it)
   TestAssert "a port that nobody listens on" && __Shown(tGot), \
         tGot begins with "Can't connect to MySQL server on '127.0.0.1' ("
end TestNobodyListens

on TestAServerThatSaysNothing
   -- The system takes the connections to a port that this engine listens
   -- on, and the engine, which is in the driver, never answers them. The
   -- timeout must end that wait too.
   __Load "a server that says nothing"
   if not sHave then exit TestAServerThatSaysNothing
   local tPort, tGot, tWant, tStart, tTook
   repeat 20
      put 20000 + random(20000) into tPort
      accept connections on port tPort with message "NothingToSay"
      put the result into tGot
      if tGot is empty then exit repeat
   end repeat
   TestAssert "a port to listen on" && __Shown(tGot), tGot is empty

   -- with the reconnect option the timeout is the connection's too, once
   put the milliseconds into tStart
   put revOpenDatabase("mysql", "127.0.0.1:" & tPort, "d", "u", "p", false, , 1, true) into tGot
   put the milliseconds - tStart into tTook
   if the platform is "Win32" then
      put "Lost connection to MySQL server at 'waiting for initial communication packet'" into tWant
   else
      put "Can't connect to MySQL server on '127.0.0.1'" into tWant
   end if
   TestAssert "a server that says nothing, with reconnect" && __Shown(tGot), tGot begins with tWant
   TestAssert "after one second" && __Shown(tTook && "ms"), tTook > 900 and tTook < 8000

   -- without it, three times the timeout. (On Windows it is the 20 seconds
   -- that the driver gives a connection there, which is long for a test.)
   if the platform is not "Win32" then
      put the milliseconds into tStart
      put revOpenDatabase("mysql", "127.0.0.1:" & tPort, "d", "u", "p", false, , 1) into tGot
      put the milliseconds - tStart into tTook
      TestAssert "a server that says nothing, without reconnect" && __Shown(tGot), \
            tGot begins with "Lost connection to MySQL server at 'reading initial communication packet'"
      TestAssert "after three seconds" && __Shown(tTook && "ms"), tTook > 2900 and tTook < 12000
   end if
   close socket tPort
end TestAServerThatSaysNothing

on NothingToSay
end NothingToSay

on TestConnecting
   __Open "connecting"
   if not sHave then exit TestConnecting
   local tGot, tId
   TestAssert "revDatabaseType" && __Shown(revDatabaseType(sDb)), revDatabaseType(sDb) is "MYSQL"
   TestAssert "the connection is listed", sDb is among the items of revOpenDatabases()
   -- the character set when a script names none
   __Query "SELECT @@character_set_client, @@character_set_connection, @@character_set_results, @@collation_connection", \
         "latin1 latin1 latin1 latin1_swedish_ci"
   __Query "SELECT DATABASE()", $OXT_TEST_MYSQL_DATABASE
   __Query "SELECT @@autocommit", "1"
   __Execute "DROP TABLE IF EXISTS oxt_names", "0"
   __Execute "CREATE TABLE oxt_names (id INT)", "0"
   TestAssert "revDatabaseTableNames lists a new table", \
         "oxt_names" is among the lines of revDatabaseTableNames(sDb)
   __Execute "DROP TABLE oxt_names", "0"
   put sDb into tId
   __Close
   TestAssert "a closed connection is not listed", tId is not among the items of revOpenDatabases()
   put __Connect(false, , , "not-the-password") into tGot
   TestAssert "a wrong password" && __Shown(tGot), \
         tGot begins with "Access denied for user '" & $OXT_TEST_MYSQL_USER & "'@"
end TestConnecting

on TestTLS
   __Open "TLS"
   if not sHave then exit TestTLS
   -- only when a script asks for it
   __Query "SHOW SESSION STATUS LIKE 'Ssl_cipher'", "Ssl_cipher "
   local tDb, tGot
   repeat for each item tTLS in "true,1"
      put __Connect(tTLS) into tDb
      -- (7.4.5 could not: "SSL connection error")
      TestAssert "connects with TLS" && tTLS && __Shown(tDb), tDb is an integer
      if tDb is an integer then
         put revDataFromQuery(tab, return, tDb, "SHOW SESSION STATUS LIKE 'Ssl_version'") into tGot
         TestAssert "the session's TLS" && __Shown(tGot), \
               tGot is "Ssl_version" & tab & "TLSv1.2" or tGot is "Ssl_version" & tab & "TLSv1.3"
         revCloseDatabase tDb
      end if
   end repeat
   __Close
end TestTLS

on TestTypes
   __Open "types"
   if not sHave then exit TestTypes
   local tCursor, tGot, tNull
   __Execute "DROP TABLE IF EXISTS oxt_types", "0"
   __Execute "CREATE TABLE oxt_types (id INT NOT NULL AUTO_INCREMENT PRIMARY KEY, a TINYINT, b SMALLINT UNSIGNED," \
         && "c MEDIUMINT, d BIGINT, e BIGINT UNSIGNED, f INT(8) ZEROFILL, g DECIMAL(20,6), h FLOAT, i DOUBLE, j BIT(8)," \
         && "k DATE, l DATETIME, m TIMESTAMP NULL, n TIME, o YEAR, p CHAR(10), q VARCHAR(200), r TINYTEXT, s TEXT," \
         && "t MEDIUMTEXT, u LONGTEXT, v BINARY(3), w VARBINARY(20), x TINYBLOB, y BLOB, z MEDIUMBLOB, aa LONGBLOB," \
         && "bb ENUM('red','green'), cc SET('x','y','z'), dd BOOLEAN, ee DATETIME(6)) DEFAULT CHARSET=latin1", "0"
   __Execute "INSERT INTO oxt_types VALUES (1, -128, 65535, -8388608, -9223372036854775808, 18446744073709551615, 42," \
         && "12345678901234.567890, 1.1, 0.1, b'01000001', '2026-12-25', '2026-12-25 13:14:15', '2026-12-25 13:14:15'," \
         && "'-838:59:59', 2026, 'ab', 'it''s', 'tiny', 'text', 'medium', 'long', 'bin', 'var', 'tb', 'blob', 'mb', 'lb'," \
         && "'green', 'x,z', true, '2026-12-25 13:14:15.123456')", "1"
   __Execute "INSERT INTO oxt_types (id) VALUES (2)", "1"
   __Query "SELECT * FROM oxt_types WHERE id = 1", "1 -128 65535 -8388608 -9223372036854775808" \
         && "18446744073709551615 00000042 12345678901234.567890 1.1 0.1 A 2026-12-25 2026-12-25 13:14:15" \
         && "2026-12-25 13:14:15 -838:59:59 2026 ab it's tiny text medium long bin var tb blob mb lb green x,z 1" \
         && "2026-12-25 13:14:15.123456"
   put revQueryDatabase(sDb, "SELECT * FROM oxt_types ORDER BY id") into tCursor
   TestAssert "a cursor" && __Shown(tCursor), tCursor is an integer
   put revDatabaseColumnNames(tCursor) into tGot
   TestAssert "revDatabaseColumnNames" && __Shown(tGot), \
         tGot is "id,a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p,q,r,s,t,u,v,w,x,y,z,aa,bb,cc,dd,ee"
   put revDatabaseColumnTypes(tCursor) into tGot
   TestAssert "revDatabaseColumnTypes" && __Shown(tGot), tGot is "INTEGER,SMALLINT,SMALLINT,INTEGER,INTEGER,INTEGER," \
         & "INTEGER,STRING,FLOAT,DOUBLE,STRING,DATE,DATETIME,TIMESTAMP,TIME,DATE,STRING,STRING,BLOB,BLOB,BLOB,BLOB," \
         & "STRING,STRING,BLOB,BLOB,BLOB,BLOB,STRING,STRING,SMALLINT,DATETIME"
   put revDatabaseColumnLengths(tCursor) into tGot
   TestAssert "revDatabaseColumnLengths" && __Shown(tGot), tGot is "11,4,5,9,20,20,8,22,12,22,8,10,19,19,10,4,10,200," \
         & "255,65535,16777215,-1,3,20,255,65535,16777215,-1,5,5,1,26"
   TestAssert "a value is not NULL", revDatabaseColumnIsNull(tCursor, 2) is false
   revMoveToNextRecord tCursor
   repeat with i = 2 to 32
      if revDatabaseColumnNumbered(tCursor, i) is not empty or not revDatabaseColumnIsNull(tCursor, i) then
         put i & space after tNull
      end if
   end repeat
   TestAssert "the NULLs are empty and NULL" && __Shown(tNull), tNull is empty
   revCloseCursor tCursor
   __Query "SELECT 1/3, 0.1+0.2, 1e100, 5 DIV 2, 7 % 4, 1.10", "0.3333 0.3 1e100 2 3 1.10"
   __Execute "DROP TABLE oxt_types", "0"
   __Close
end TestTypes

on TestText
   __Open "text"
   if not sHave then exit TestText
   local tText, tValues, tBytes, tHex, tCursor, tGot
   -- a script's text and a column of UTF-8, both ways
   put "caf" & numToChar(233) && numToChar(252) & "ber" && numToChar(169) into tText
   __Execute "DROP TABLE IF EXISTS oxt_text", "0"
   __Execute "CREATE TABLE oxt_text (id INT, t VARCHAR(100), b LONGBLOB) CHARACTER SET utf8mb4", "0"
   if the platform is not "MacOS" then
      -- (numToChar's are the platform's characters, which latin1 has there)
      revExecuteSQL sDb, "INSERT INTO oxt_text (id, t) VALUES (1, '" & tText & "')"
      put the result into tGot
      TestAssert "text in the statement" && __Shown(tGot), tGot is 1
      put 2 into tValues[1]
      put tText into tValues[2]
      revExecuteSQL sDb, "INSERT INTO oxt_text (id, t) VALUES (:1, :2)", "tValues"
      put the result into tGot
      TestAssert "text through a placeholder" && __Shown(tGot), tGot is 1
      __Query "SELECT HEX(t) FROM oxt_text ORDER BY id", "636166C3A920C3BC62657220C2A9|636166C3A920C3BC62657220C2A9"
      put revDataFromQuery(tab, return, sDb, "SELECT t FROM oxt_text ORDER BY id") into tGot
      TestAssert "the text comes back as it was", tGot is tText & return & tText
   end if

   -- what a placeholder must keep apart from the statement
   put "it's " & quote & "q" & quote & " \ 100% _ ; -- /* */ :1" & return & tab & "end" into tText
   put revDataFromQuery(tab, "|", sDb, "SELECT :1", "tText") into tGot
   TestAssert "quotes, backslashes and line ends through a placeholder", tGot is tText
   put "one" into tValues[1]
   put 2.5 into tValues[2]
   put revDataFromQuery(space, "|", sDb, "SELECT :1, :2, :1, :2 + 1, :1 = 'one'", "tValues") into tGot
   TestAssert "values of an array" && __Shown(tGot), tGot is "one 2.5 one 3.5 1"

   -- every byte
   repeat with i = 0 to 255
      put numToByte(i) after tBytes
      put format("%02X", i) after tHex
   end repeat
   __Query "SELECT 1", "1"
   put revDataFromQuery(tab, "|", sDb, "SELECT HEX(:1)", "*btBytes") into tGot
   TestAssert "every byte through a placeholder", tGot is tHex
   repeat 10
      put tBytes after tBytes
   end repeat
   revExecuteSQL sDb, "INSERT INTO oxt_text (id, b) VALUES (3, :1)", "*btBytes"
   put the result into tGot
   TestAssert "a quarter of a megabyte" && __Shown(tGot), tGot is 1
   put revQueryDatabase(sDb, "SELECT b, LENGTH(b) FROM oxt_text WHERE id = 3") into tCursor
   get revDatabaseColumnNumbered(tCursor, 1, "tGot")
   TestAssert "its length on the server", revDatabaseColumnNumbered(tCursor, 2) is 262144
   TestAssert "it comes back as it was" && __Shown(the number of bytes in tGot), tGot is tBytes
   revCloseCursor tCursor

   -- a character set in which a backslash can be the second half of a
   -- character, chosen by a statement (7.4.5 gave BF5C27..., the value with
   -- a backslash more)
   __Execute "SET NAMES gbk", "0"
   put numToByte(191) & "' OR 1=1 -- " into tText
   put revDataFromQuery(tab, "|", sDb, "SELECT HEX(:1)", "tText") into tGot
   TestAssert "a quote after half a character" && __Shown(tGot), tGot is "BF27204F5220313D31202D2D20"
   __Execute "SET NAMES latin1", "0"
   __Execute "DROP TABLE oxt_text", "0"
   __Close
end TestText

on TestStatementsAndTheirErrors
   __Open "statements"
   if not sHave then exit TestStatementsAndTheirErrors
   __Execute "DROP TABLE IF EXISTS oxt_rows", "0"
   __Execute "CREATE TABLE oxt_rows (id INT PRIMARY KEY AUTO_INCREMENT, v INT) ENGINE=InnoDB", "0"
   -- the result is the rows changed, not those found
   __Execute "INSERT INTO oxt_rows (v) VALUES (1), (2), (3)", "3"
   __Execute "UPDATE oxt_rows SET v = v + 1", "3"
   __Execute "UPDATE oxt_rows SET v = v", "0"
   __Execute "UPDATE oxt_rows SET v = 3", "2"
   __Execute "REPLACE INTO oxt_rows VALUES (1, 10)", "2"
   __Execute "INSERT INTO oxt_rows VALUES (1, 11) ON DUPLICATE KEY UPDATE v = 12", "2"
   __Execute "START TRANSACTION", "0"
   __Execute "DELETE FROM oxt_rows", "3"
   __Execute "ROLLBACK", "0"
   __Query "SELECT * FROM oxt_rows ORDER BY id", "1 12|2 3|3 3"
   __Query "SELECT * FROM oxt_rows WHERE id > 99", ""
   -- errors are the server's words, with revdberr before them from a query
   __Execute "CREATE TABLE oxt_rows (id INT)", "Table 'oxt_rows' already exists"
   __Execute "INSERT INTO oxt_rows VALUES (1, 2, 3)", "Column count doesn't match value count at row 1"
   __Query "SELECT * FROM oxt_none", "revdberr,Table '" & $OXT_TEST_MYSQL_DATABASE & ".oxt_none' doesn't exist"
   __Execute "", "Query was empty"
   __Query "", "revdberr,Query was empty"
   -- one statement at a time
   local tGot
   revExecuteSQL sDb, "SET @a = 1; SET @b = 2"
   put the result into tGot
   TestAssert "two statements at once are refused" && __Shown(tGot), \
         tGot begins with "You have an error in your SQL syntax;"
   put revDatabaseConnectResult(sDb) into tGot
   TestAssert "revDatabaseConnectResult has the last error" && __Shown(tGot), \
         tGot begins with "You have an error in your SQL syntax;"
   __Query "SELECT 'here'", "here"
   __Execute "DROP TABLE oxt_rows", "0"
   __Close
end TestStatementsAndTheirErrors

on TestCursors
   __Open "cursors"
   if not sHave then exit TestCursors
   local tCursor, tSeen
   put revQueryDatabase(sDb, "SELECT 1 AS n, 'a' AS t UNION ALL SELECT 2, 'b' UNION ALL SELECT 3, NULL") into tCursor
   TestAssert "a cursor" && __Shown(tCursor), tCursor is an integer
   TestAssert "revNumberOfRecords", revNumberOfRecords(tCursor) is 3
   repeat until revQueryIsAtEnd(tCursor)
      put revDatabaseColumnNamed(tCursor, "n") & revDatabaseColumnNamed(tCursor, "t") & comma after tSeen
      revMoveToNextRecord tCursor
   end repeat
   repeat until revQueryIsAtStart(tCursor)
      put revDatabaseColumnNamed(tCursor, "n") & comma after tSeen
      revMoveToPreviousRecord tCursor
   end repeat
   revMoveToLastRecord tCursor
   put revDatabaseColumnNumbered(tCursor, 1) & "/" & revCurrentRecord(tCursor) & comma after tSeen
   revMoveToFirstRecord tCursor
   put revDatabaseColumnNumbered(tCursor, 1) & "/" & revCurrentRecord(tCursor) & comma after tSeen
   revMoveToRecord tCursor, 1
   put revDatabaseColumnNumbered(tCursor, 1) & "/" & revCurrentRecord(tCursor) after tSeen
   TestAssert "forwards, backwards and to a record" && __Shown(tSeen), tSeen is "1a,2b,3,3,2,1,3/2,1/0,2/1"
   __Query "SELECT 'beside it'", "beside it"
   TestAssert "the cursor is where it was", revDatabaseColumnNumbered(tCursor, 1) is 2
   revCloseCursor tCursor
   __Close
end TestCursors

on TestTheTimeout
   __Open "the timeout"
   if not sHave then exit TestTheTimeout
   local tDb, tGot, tStart, tTook, tTimes
   -- three times what the script says, but on Windows once
   put 3 into tTimes
   if the platform is "Win32" then put 1 into tTimes
   put __Connect(false, 1) into tDb
   put revDataFromQuery(tab, return, tDb, "SELECT SLEEP(0.5)") into tGot
   TestAssert "an answer within the timeout" && __Shown(tGot), tGot is 0
   put the milliseconds into tStart
   put revDataFromQuery(tab, return, tDb, "SELECT SLEEP(30)") into tGot
   put the milliseconds - tStart into tTook
   TestAssert "no answer within the timeout" && __Shown(tGot), \
         tGot is "revdberr,Lost connection to MySQL server during query"
   TestAssert "after" && tTimes && "times one second" && __Shown(tTook && "ms"), \
         tTook > tTimes * 1000 - 100 and tTook < tTimes * 1000 + 9000
   put revDataFromQuery(tab, return, tDb, "SELECT 1") into tGot
   TestAssert "the connection is gone then" && __Shown(tGot), tGot is "revdberr,MySQL server has gone away"
   revCloseDatabase tDb
   -- 0 is for ever, and a value that is no number is 20 seconds
   repeat for each item tTimeout in "0,abc,-5,99999999"
      put __Connect(false, tTimeout) into tDb
      put revDataFromQuery(tab, return, tDb, "SELECT SLEEP(0.2)") into tGot
      TestAssert "a timeout of" && tTimeout && __Shown(tGot), tGot is 0
      revCloseDatabase tDb
   end repeat
   __Close
end TestTheTimeout

on TestAServerThatHangsUp
   __Open "a server that hangs up"
   if not sHave then exit TestAServerThatHangsUp
   local tDb, tGot
   repeat for each item tReconnect in "false,true"
      put __Connect(false, 5, tReconnect) into tDb
      get revDataFromQuery(tab, return, tDb, "SELECT CONNECTION_ID()")
      __Execute "KILL" && it, "0"
      wait 300 milliseconds
      put revDataFromQuery(tab, return, tDb, "SELECT 'here'") into tGot
      if tReconnect then
         TestAssert "with reconnect, the query is made on a new connection" && __Shown(tGot), tGot is "here"
         put revDataFromQuery(space, return, tDb, "SELECT @@character_set_client, @@collation_connection") into tGot
         TestAssert "in the same character set" && __Shown(tGot), tGot is "latin1 latin1_swedish_ci"
      else
         -- the text that scripts look for, to connect again themselves
         TestAssert "without reconnect, the query says so" && __Shown(tGot), \
               tGot is "revdberr,MySQL server has gone away"
         revExecuteSQL tDb, "SET @a = 1"
         put the result into tGot
         TestAssert "so does the next statement" && __Shown(tGot), tGot is "MySQL server has gone away"
      end if
      revCloseDatabase tDb
   end repeat
   __Close
end TestAServerThatHangsUp

on TestLoadDataLocal
   -- A statement that has the client send a file of this computer: only on
   -- Windows, as in 7.4.5, however the statement begins
   __Open "LOAD DATA LOCAL"
   if not sHave then exit TestLoadDataLocal
   local tFile, tLoads, tSql, tGot
   put the tempName into tFile
   put "1" & numToChar(10) & "2" & numToChar(10) into url ("binfile:" & tFile)
   __Execute "CREATE TEMPORARY TABLE oxt_load (a INT)", "0"
   put the platform is "Win32" into tLoads
   repeat for each item tStart in "LOAD, load,/* a */ LOAD"
      put tStart && "DATA LOCAL INFILE '" & tFile & "' INTO TABLE oxt_load" into tSql
      revExecuteSQL sDb, tSql
      put the result into tGot
      TestAssert tStart && "DATA LOCAL" && __Shown(tGot), (tGot is 2) is tLoads
   end repeat
   if tLoads then
      __Query "SELECT COUNT(*) FROM oxt_load", "6"
   else
      __Query "SELECT COUNT(*) FROM oxt_load", "0"
   end if
   delete file tFile
   __Close
end TestLoadDataLocal
