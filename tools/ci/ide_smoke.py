#!/usr/bin/env python3
"""Start the IDE from a package made by tools/package.py and check it works.

    python3 tools/ci/ide_smoke.py OXTB7-linux-x86_64 linux-x86_64-bin
    python3 tools/ci/ide_smoke.py OXTB7-mac mac-bin

On Linux it needs a display (CI runs it under xvfb-run).

The server engine from the build folder makes a small stack; the IDE engine
of the package opens it as a document, the way a user double-clicks one.
Once the IDE has started, the stack writes the engine version and the
externals the IDE loaded to a file and quits. The check passes when the IDE
started at all (an engine that cannot find its Toolset stops with "Startup
error") and loaded every external the package lists in Externals.txt.
"""

import os
import subprocess
import sys
import tempfile

MAKE_STACK = '''<?lc
create stack "oxtb7IdeSmoke"
put "on openStack" & cr & \\
    "  send " & quote & "smokeReport" & quote & " to me in 2 seconds" & cr & \\
    "end openStack" & cr & \\
    "on smokeReport" & cr & \\
    "  local tOut" & cr & \\
    "  put the version & cr & the externals of stack " & quote & "home" & quote & " into tOut" & cr & \\
    "  put tOut into URL (" & quote & "binfile:" & quote & " & $OXTB7_SMOKE_OUT)" & cr & \\
    "  quit 0" & cr & \\
    "end smokeReport" into tScript
set the script of stack "oxtb7IdeSmoke" to tScript
save stack "oxtb7IdeSmoke" as $OXTB7_SMOKE_STACK
if there is a file $OXTB7_SMOKE_STACK then
  put "made"
else
  put "not made: " & the result
end if
?>
'''


def engine_name(folder, stem):
    exe = os.path.join(folder, stem + '.exe')
    return exe if os.path.isfile(exe) else os.path.join(folder, stem)


def mac_app(package):
    app = os.path.join(package, 'oxtl7.app')
    return app if os.path.isdir(app) else None


def ide_paths(package):
    """(IDE engine executable, folder holding Toolset and Externals)."""
    app = mac_app(package)
    if app:
        return os.path.join(app, 'Contents', 'MacOS', 'oxtl7'), os.path.join(app, 'Contents', 'Tools')
    return engine_name(package, 'oxtl7'), package


def declared_externals(package):
    path = os.path.join(ide_paths(package)[1], 'Externals', 'Externals.txt')
    with open(path, encoding='utf-8') as f:
        return [line.split(',', 1)[1].strip() for line in f if ',' in line]


def check_report(report, externals):
    """Return the list of problems with the report the smoke stack wrote."""
    lines = [l.strip() for l in report.replace('\r\n', '\n').replace('\r', '\n').split('\n') if l.strip()]
    if not lines:
        return ['the IDE wrote an empty report']
    problems = []
    loaded = {os.path.basename(l.replace('\\', '/')) for l in lines[1:]}
    for name in externals:
        if name not in loaded:
            problems.append('the IDE did not load the external %s' % name)
    return problems


def main(argv):
    if len(argv) != 3:
        print(__doc__)
        raise SystemExit(2)
    package, bin_folder = (os.path.abspath(a) for a in argv[1:])
    work = tempfile.mkdtemp(prefix='oxtb7-ide-smoke-')
    env = dict(os.environ,
               OXTB7_SMOKE_STACK=os.path.join(work, 'smoke.livecode').replace('\\', '/'),
               OXTB7_SMOKE_OUT=os.path.join(work, 'report.txt').replace('\\', '/'))
    maker = os.path.join(work, 'make-stack.lc')
    with open(maker, 'w', encoding='utf-8', newline='\n') as f:
        f.write(MAKE_STACK)
    made = subprocess.run([engine_name(bin_folder, 'server-community'), maker],
                          capture_output=True, timeout=120, env=env)
    if b'made' not in made.stdout:
        print('the server engine could not make the smoke stack:')
        print(made.stdout.decode('utf-8', 'replace'), made.stderr.decode('utf-8', 'replace'))
        return 1

    ide = ide_paths(package)[0]
    try:
        run = subprocess.run([ide, env['OXTB7_SMOKE_STACK']], cwd=package, env=env,
                             capture_output=True, timeout=180)
        log = (run.stdout + run.stderr).decode('utf-8', 'replace')
        code = run.returncode
    except subprocess.TimeoutExpired as e:
        log = ((e.stdout or b'') + (e.stderr or b'')).decode('utf-8', 'replace')
        code = 'timeout'
    log = '\n'.join(l for l in log.splitlines() if not l.startswith('[stub]'))

    if not os.path.isfile(env['OXTB7_SMOKE_OUT']):
        print('IDE smoke test failed: the IDE never ran the smoke stack (exit %s)' % code)
        print(log)
        return 1
    with open(env['OXTB7_SMOKE_OUT'], encoding='utf-8', errors='replace') as f:
        report = f.read()
    problems = check_report(report, declared_externals(package))
    if problems:
        print('IDE smoke test failed:\n  ' + '\n  '.join(problems))
        print('--- report\n' + report + '\n--- log\n' + log)
        return 1
    print('IDE smoke test passed: version %s, externals %s'
          % (report.splitlines()[0].strip(), ', '.join(declared_externals(package))))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
