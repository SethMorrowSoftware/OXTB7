script "CoreDatabaseSqliteResults"
/*
What a script gets from SQLite through revDB, as 7.4.5 (SQLite 3.8.10.2)
gave it: revDB reads every value as text, so the text SQLite writes for a
number is what a script sees. SQLite is now 3.54.1, which by itself writes
a real with 17 digits (0.30000000000000004 for 0.1 + 0.2); the driver
keeps 15 on every connection (thirdparty/libsqlite/src/sqlitedataset.cpp)
and these tests hold the answers. Every expected text was recorded on
7.4.5 for Linux x86_64.

The external and its driver are looked for beside the engine, where a
build leaves them; where they are not, the tests are skipped.
*/

local sDb, sFile, sHave

private function __Extension
   switch the platform
      case "MacOS"
         return "bundle"
      case "Win32"
         return "dll"
   end switch
   return "so"
end __Extension

-- (this runner calls no setup handler: each test opens and closes)
private command __Open
   local tFolder, tExternal
   put false into sHave
   put specialFolderPath("engine") into tFolder
   put tFolder & "/revdb." & __Extension() into tExternal
   if there is not a file tExternal and there is not a folder tExternal then exit __Open
   if there is not a file (tFolder & "/dbsqlite." & __Extension()) \
         and there is not a folder (tFolder & "/dbsqlite." & __Extension()) then exit __Open
   if there is not a stack "revdb External" then
      set the externals of the templateStack to tExternal
      create invisible stack "revdb External"
      set the externals of the templateStack to empty
      start using stack "revdb External"
   end if
   if the externalFunctions of stack "revdb External" is empty then exit __Open
   revSetDatabaseDriverPath tFolder
   put the tempName & ".sqlite" into sFile
   put revOpenDatabase("sqlite", sFile,,,,) into sDb
   if sDb is not an integer then exit __Open
   put true into sHave
   revExecuteSQL sDb, "CREATE TABLE t (id INTEGER PRIMARY KEY, r REAL, s TEXT, n NUMERIC, b BLOB, d DATE)"
   revExecuteSQL sDb, "INSERT INTO t VALUES (1, 0.1, 'alpha', '1.10', x'00ff10', '2026-12-23')"
   revExecuteSQL sDb, "INSERT INTO t VALUES (2, 1.0/3, 'Beta', 3.0, NULL, '1969-07-20 20:17:40')"
   revExecuteSQL sDb, "INSERT INTO t VALUES (3, 100.0, 'gamma''s', 2.5, x'', 'now')"
   revExecuteSQL sDb, "INSERT INTO t VALUES (4, 9007199254740993, 'four', '9007199254740993', 'text', NULL)"
end __Open

private command __Close
   if sHave then
      revCloseDatabase sDb
      delete file sFile
   end if
end __Close

private command __Query pSql, pWanted
   local tGot
   if not sHave then
      TestSkip pSql, "no revdb and SQLite driver beside this engine"
      exit __Query
   end if
   put revDataFromQuery(tab, "|", sDb, pSql) into tGot
   replace tab with space in tGot
   TestAssert pSql && "gives" && pWanted && "(" & tGot & ")", tGot is pWanted
end __Query

on TestRealsAreWrittenWithFifteenDigits
   __Open
   __Query "SELECT 0.1 + 0.2, 4.35 * 100, 1.0/3", "0.3 435.0 0.333333333333333"
   __Query "SELECT 1e15, 1e16, 1.5e-7, 0.000001, 100.0, 1e2, 2.50", "1.0e+15 1.0e+16 1.5e-07 1.0e-06 100.0 100.0 2.5"
   __Query "SELECT 1e300*1e10, -1e300*1e10", "Inf -Inf"
   __Query "SELECT r FROM t ORDER BY id", "0.1|0.333333333333333|100.0|9.00719925474099e+15"
   __Query "SELECT quote(1.5), quote(0.1), quote(1e300), 'a' || 2.0", "1.5 0.1 1.0e+300 a2.0"
   -- (quote of a real that 15 digits do not give back is in the exponent
   -- form, as it was; 7.4.5 wrote 21 digits there, 3.00000000000000044408e-01,
   -- and SQLite now writes 18, the one difference in a number's text)
   __Query "SELECT quote(0.1 + 0.2)", "3.00000000000000044e-01"
   __Query "SELECT sum(r), avg(n), total(id) FROM t WHERE id < 4", "100.433333333333 2.2 6.0"
   __Close
end TestRealsAreWrittenWithFifteenDigits

on TestWholeNumbersAndTypes
   __Open
   __Query "SELECT 1/3, 5 % 3, 7 / 2, 7 / 2.0, 123456789012345678", "0 2 3 3.5 123456789012345678"
   __Query "SELECT typeof(r), typeof(s), typeof(n), typeof(b), typeof(d) FROM t WHERE id = 2", "real text integer null text"
   __Query "SELECT n FROM t ORDER BY id", "1.1|3|2.5|9007199254740993"
   __Query "SELECT CAST('12abc' AS INTEGER), CAST(3.9 AS INTEGER), CAST('1e3' AS REAL), 1 == 1.0, '1' == 1", "12 3 1000.0 1 0"
   __Query "SELECT round(2.5), round(-2.5), round(1.005, 2), abs(-3), max(1, 2.0, '3')", "3.0 -3.0 1.0 3 3"
   __Close
end TestWholeNumbersAndTypes

on TestTextAndDates
   __Open
   __Query "SELECT substr('hello', 2, 3), trim('  x  '), replace('aXbX', 'X', '-'), instr('hello', 'l'), hex('abc'), quote('it''s')", "ell x a-b- 3 616263 'it''s'"
   __Query "SELECT 'a' = 'A', 'a' LIKE 'A', 'abc' GLOB 'a*', 'x' < 1, 2 < '10', '2' < '10'", "0 1 1 0 1 0"
   __Query "SELECT date('2026-12-23', '+1 month'), time('12:00', '-90 minutes'), datetime(0, 'unixepoch'), julianday('2000-01-01')", "2027-01-23 10:30:00 1970-01-01 00:00:00 2451544.5"
   __Query "SELECT id FROM t WHERE s = " & quote & "alpha" & quote, "1"
   __Query "SELECT s FROM t ORDER BY s COLLATE NOCASE", "alpha|Beta|four|gamma's"
   __Query "WITH RECURSIVE c(x) AS (SELECT 1 UNION ALL SELECT x + 1 FROM c WHERE x < 5) SELECT sum(x) FROM c", "15"
   __Close
end TestTextAndDates

on TestStatementsAndTheirErrors
   __Open
   if not sHave then
      TestSkip "statements", "no revdb and SQLite driver beside this engine"
      exit TestStatementsAndTheirErrors
   end if
   revExecuteSQL sDb, "INSERT INTO t (s) VALUES ('five')"
   TestAssert "an insert gives the rows it changed", the result is 1
   revExecuteSQL sDb, "INSERT INTO t VALUES (1, 1, 'dup', 1, 1, 1)"
   TestAssert "a key twice is refused in the words it was (" & the result & ")", the result is "UNIQUE constraint failed: t.id"
   revExecuteSQL sDb, "INSERT INTO nosuch VALUES (1)"
   TestAssert "no such table", the result is "no such table: nosuch"
   TestAssert "a query's error", revDataFromQuery(tab, return, sDb, "SELEC 1") is "revdberr,Database Error: near " & quote & "SELEC" & quote & ": syntax error"
   TestAssert "a column that is not there", revDataFromQuery(tab, return, sDb, "SELECT nosuchcolumn FROM t") is "revdberr,Database Error: no such column: nosuchcolumn"
   revExecuteSQL sDb, "UPDATE t SET n = n + 1 WHERE id < 3"
   TestAssert "an update gives the rows it changed", the result is 2
   revExecuteSQL sDb, "BEGIN TRANSACTION"
   revExecuteSQL sDb, "INSERT INTO t (s) VALUES ('rolled')"
   revExecuteSQL sDb, "ROLLBACK"
   TestAssert "a rollback takes the row away", revDataFromQuery(tab, return, sDb, "SELECT count(*) FROM t WHERE s = 'rolled'") is 0
   TestAssert "the table is listed", revDatabaseTableNames(sDb) is "t"
   __Close
end TestStatementsAndTheirErrors

on TestACursor
   __Open
   local tCursor
   if not sHave then
      TestSkip "a cursor", "no revdb and SQLite driver beside this engine"
      exit TestACursor
   end if
   put revQueryDatabase(sDb, "SELECT * FROM t ORDER BY id") into tCursor
   TestAssert "it opens", tCursor is an integer
   TestAssert "its columns", revDatabaseColumnNames(tCursor) is "id,r,s,n,b,d"
   TestAssert "its records", revNumberOfRecords(tCursor) is 4
   TestAssert "a real by its name", revDatabaseColumnNamed(tCursor, "r") is "0.1"
   revCloseCursor tCursor
   __Close
end TestACursor
