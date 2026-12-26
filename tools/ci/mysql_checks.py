#!/usr/bin/env python3
"""Run the MySQL driver's tests with an engine of a build against real
MySQL and MariaDB servers.

    python3 tools/ci/mysql_checks.py <engine> [--image IMAGE] ... [--server HOST:PORT] ...

<engine> is the standalone engine of a build (standalone-community in
linux-<arch>-bin), with revdb and dbmysql beside it. The tests are
tests/lcs/core/database/mysql-driver.livecodescript, which
tools/ci/lcs_tests.py runs too, there without a server: most of them are
skipped then, and this is where they run.

Each server is a container that this script starts with docker and removes
again. The default is one for each login that the driver's client library
(thirdparty/libmysql, MariaDB Connector/C) must manage: MySQL 8.0 with
mysql_native_password, which was all that the library up to 7.4.5 could
do, MySQL 8.4 with its own caching_sha2_password, and MariaDB. The images
come from Google's mirror of Docker Hub.

--image names other ones instead. --server uses a server that is running,
which needs the user, password and database that this script gives to its
own (USER, PASSWORD and DATABASE below), with TLS and local_infile on.

The check fails when a test fails or the engine crashes in one, and when a
test is skipped: with a server there is no reason to. The exit code is 0
when every test passed.
"""

import argparse
import concurrent.futures
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, '..', '..'))
LCS = os.path.join(REPO, 'tests', 'lcs')
SCRIPT = 'core/database/mysql-driver.livecodescript'
RUNNER = '_testrunner.livecodescript'

MIRROR = 'mirror.gcr.io/library/'
USER, PASSWORD, DATABASE = 'oxt', 'oxt-test-password', 'oxt_test'
# an image, and what its server is started with besides local_infile
IMAGES = {
    'mysql:8.0': ['--default-authentication-plugin=mysql_native_password'],
    'mysql:8.4': [],
    'mariadb:11.4': [],
}
# seconds: to fetch an image, for a server to answer, for one test
PULL, START, TEST = 300, 180, 120


def docker(*args, timeout=60):
    p = subprocess.run(['docker', *args], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout)
    return p.returncode, p.stdout.decode('utf-8', 'replace').strip()


class Server:
    """A container of an image, on a port of this computer that docker picks"""

    def __init__(self, image):
        self.name = image
        # MariaDB's image has its client under its own name
        self.client = 'mariadb' if image.startswith('mariadb') else 'mysql'
        self.container = None
        self.host = None

    def start(self):
        for wait in (10, 20, None):
            code, said = docker('pull', '-q', MIRROR + self.name, timeout=PULL)
            if code == 0:
                break
            if wait is None:
                raise RuntimeError('could not fetch %s: %s' % (self.name, said[-500:]))
            time.sleep(wait)
        # (MariaDB's image takes the MYSQL_ settings as well as its own)
        code, said = docker('run', '-d', '-p', '127.0.0.1::3306',
                            '-e', 'MYSQL_ROOT_PASSWORD=' + PASSWORD, '-e', 'MYSQL_DATABASE=' + DATABASE,
                            '-e', 'MYSQL_USER=' + USER, '-e', 'MYSQL_PASSWORD=' + PASSWORD,
                            MIRROR + self.name, '--local-infile=1', *IMAGES.get(self.name, []))
        if code:
            raise RuntimeError('could not start %s: %s' % (self.name, said[-500:]))
        self.container = said.splitlines()[-1]
        # The image first starts a server of its own, without TCP, to make
        # the database: an answer over TCP is the real one's.
        end = time.monotonic() + START
        while docker('exec', self.container, self.client, '-h', '127.0.0.1', '-u' + USER, '-p' + PASSWORD,
                     '-e', 'SELECT 1', DATABASE)[0]:
            if time.monotonic() > end:
                raise RuntimeError('%s did not start: %s' % (self.name, docker('logs', '--tail', '20',
                                                                               self.container)[1]))
            time.sleep(1)
        code, said = docker('port', self.container, '3306/tcp')
        self.host = said.splitlines()[0]

    def stop(self):
        if self.container:
            docker('rm', '-f', '-v', self.container)
            self.container = None


class Running:
    """A server that someone else started"""

    def __init__(self, host):
        self.name = self.host = host

    def start(self):
        pass

    def stop(self):
        pass


def tests():
    """The names of the script's tests, as its runner finds them"""
    with open(os.path.join(LCS, *SCRIPT.split('/')), encoding='utf-8') as f:
        return re.findall(r'(?m)^on (Test\w+)', f.read())


def problems(code, output):
    """What is wrong with one test's output: a line for each check that
    failed or was skipped, and what stopped the engine"""
    lines = [l.rstrip() for l in output.splitlines()]
    found = [l for l in lines if l.startswith('not ok') or re.search(r'(?i)# *skip', l)]
    if code != 0:
        found.append('the engine stopped with %s' % ('no answer' if code is None else 'status %d' % code))
        found += [l for l in lines if l and not re.match(r'ok\b|not ok', l)][-6:]
    elif not any(l.startswith('ok') for l in lines):
        found.append('it checked nothing')
    return found


def run(engine, server, name):
    """(status, output) of one test, in a copy of tests/lcs of its own;
    status None when it ran out of time"""
    work = tempfile.mkdtemp(prefix='oxtb7-mysql-')
    try:
        folder = os.path.join(work, 'lcs')
        shutil.copytree(LCS, folder)
        env = dict(os.environ, TERM='dumb', OXT_TEST_MYSQL_HOST=server.host, OXT_TEST_MYSQL_DATABASE=DATABASE,
                   OXT_TEST_MYSQL_USER=USER, OXT_TEST_MYSQL_PASSWORD=PASSWORD)
        for var in ('DISPLAY', 'WAYLAND_DISPLAY'):
            env.pop(var, None)
        try:
            p = subprocess.run([os.path.abspath(engine), '-ui', RUNNER, 'invoke', SCRIPT, name], cwd=folder, env=env,
                               stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=TEST)
            return p.returncode, p.stdout.decode('utf-8', 'replace')
        except subprocess.TimeoutExpired as e:
            return None, (e.stdout or b'').decode('utf-8', 'replace')
    finally:
        shutil.rmtree(work, ignore_errors=True)


def check(engine, server):
    """[(test, problems)] of the server's tests, one after the other: they
    use the same tables"""
    server.start()
    return [(name, problems(*run(engine, server, name))) for name in tests()]


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('engine', help='the standalone engine of a build')
    ap.add_argument('--image', action='append', default=[], help='a server\'s image (default: %s)' % ', '.join(IMAGES))
    ap.add_argument('--server', action='append', default=[], metavar='HOST:PORT', help='a server that is running')
    args = ap.parse_args(argv)
    if not os.path.isfile(args.engine):
        print('no engine: %s' % args.engine)
        return 2
    servers = [Running(host) for host in args.server]
    servers += [Server(image) for image in args.image or ([] if args.server else IMAGES)]
    ok = True
    with concurrent.futures.ThreadPoolExecutor(len(servers)) as pool:
        try:
            results = [(s, pool.submit(check, args.engine, s)) for s in servers]
            for server, result in results:
                try:
                    found = result.result()
                except (OSError, RuntimeError, subprocess.SubprocessError) as e:
                    print('%s: %s' % (server.name, e))
                    ok = False
                    continue
                bad = [(name, why) for name, why in found if why]
                print('%s: %d of %d tests passed' % (server.name, len(found) - len(bad), len(found)))
                for name, why in bad:
                    print('  FAIL  ' + name)
                    for line in why:
                        print('        | ' + line)
                ok = ok and bool(found) and not bad
        finally:
            for server in servers:
                server.stop()
    print('MySQL driver: %s' % ('passed' if ok else 'FAILED'))
    return 0 if ok else 1


if __name__ == '__main__':
    sys.exit(main())
