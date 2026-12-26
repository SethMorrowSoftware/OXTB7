# Notice of modifications

OXTB7 is a modified version of **LiveCode Community 7.1.4**, the GPLv3
edition of LiveCode by LiveCode Ltd and its contributors (2015), carried on
through Tom Perry's **OXT Lite 7**. GPLv3 section 5(a) asks a modified work
to say that it was modified, and when. This file says so.

- **What changed, and when.** This repository's Git history starts with
  LiveCode Community 7.1.4 unmodified (its first commit), followed by OXT
  Lite 7 as one commit (Tom Perry's changes, made up to November 2026), and
  then OXTB7's own changes (from December 2026). `git diff` between any of
  them shows the modifications exactly.
- **Files that came from LiveCode Community** and differ from it were
  modified for OXT Lite 7 (up to 2026) or OXTB7 (2026 onwards). This
  includes the IDE's binary stacks (`.livecode`, `.rev`), which cannot
  carry a comment, and the IDE, which OXT Lite 7 moved to the installed
  `ide/Tools` layout.
- **Files taken from OpenXTalk-Beyond.** The Python 3 version of gyp in
  `gyp/` and `util/invoke-unix.bat` come from
  [OpenXTalk-Beyond](https://github.com/SethMorrowSoftware/OpenXTalk-Beyond),
  which modified them from LiveCode Community and says so at the top of
  each file; its history shows those changes. The MySQL client library in
  `thirdparty/libmysql/` (MariaDB Connector/C) comes from there too, and its
  `ORIGIN` file lists the changes made there and here.
- **Other projects' libraries** in `thirdparty/` keep their own licences.
  Changes to them are listed in the history in the same way.

This file, [CREDITS.md](CREDITS.md) and the notices at the top of the
files taken from OpenXTalk-Beyond are among the attribution notices that
[ADDITIONAL-TERMS.md](ADDITIONAL-TERMS.md) (GPLv3 section 7(b)) asks
those who pass on the OXTB7 contributors' work to keep.
