# Security policy

## Reporting a vulnerability

Please report security problems privately, not in a public issue.

Use GitHub's private reporting form:
<https://github.com/SethMorrowSoftware/OXTB7/security/advisories/new>
(you need to be signed in to GitHub). Only the maintainers can see the
report.

If the form says that it is not available, open an ordinary
[issue](https://github.com/SethMorrowSoftware/OXTB7/issues) that says only
that you have a security report and would like a private way to send it.
Do not include any details of the problem in that issue. A maintainer can
then open a draft security advisory, which only the maintainers and the
people added to it can see, and add you to it.

Please include:

- the OXTB7 version and build number (Help > About OXTB7, or
  `the version` and `the buildNumber` in the Message Box) and your
  operating system;
- which download you use (for example `OXTB7-windows-x64.zip`);
- what an attacker can do, and what they need first (for example, "a
  user opens a crafted stack file");
- steps, or a small stack or script, that show the problem.

This is a small volunteer project. There is no bug bounty and no
guaranteed response time, but reports are read and answered as soon as
possible. Please give us a reasonable time to fix a problem before you
make it public.

## Supported versions

Fixes go into the newest release; see [CHANGELOG.md](CHANGELOG.md). Older
releases are not updated.

## What counts

A stack, a picture or another file that makes the engine crash, hang or
read or write memory it should not when it is opened is a security
problem here, as is anything that lets a file or a network answer run
code the user did not ask for. A script that the user runs can do what
the user can: that is how xTalk works, and not a vulnerability.
