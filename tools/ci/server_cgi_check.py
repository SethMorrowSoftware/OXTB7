#!/usr/bin/env python3
"""Send the server engine CGI requests and compare what a page reads from
them with a table.

    python3 tools/ci/server_cgi_check.py <server engine>

The engine is started as a web server starts it for a CGI request: no
arguments, the page in PATH_TRANSLATED, the query in QUERY_STRING and the
cookies in HTTP_COOKIE. tests/smoke/cgi/page.lc prints the keys and values
of $_GET and $_COOKIE; tests/smoke/cgi/requests.txt holds each request and
its answer. Queries and cookies with a "%" that no two hex digits follow,
encoded CR LFs and stray spaces are among them: three of them made 7.4.5's
engine exit on signal 11, and every other answer is the one 7.4.5 gave.

One more request is sent with a variable in the environment whose bytes
are not text: the engine left $_SERVER half made and crashed before the
page ran.

check_build_output.py --server-test runs this with each build's server
engine, and asan_tests.py with the one built with AddressSanitizer.
"""

import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, '..', '..'))
CGI = os.path.join(REPO, 'tests', 'smoke', 'cgi')
PAGE = os.path.join(CGI, 'page.lc')
REQUESTS = os.path.join(CGI, 'requests.txt')

# what a process needs of the environment it is started from, where there
# is such a variable (Windows will not start a program without SystemRoot)
KEEP = ('SYSTEMROOT', 'SystemRoot', 'PATH', 'LD_LIBRARY_PATH', 'LIBRARY_PATH', 'ASAN_OPTIONS',
        'QEMU_LD_PREFIX', 'TEMP', 'TMP')


def read_requests(path=REQUESTS):
    """[(query, cookie, answer)]; a line is "<query>|<cookie>|<answer>",
    and "#" begins a comment line"""
    out = []
    with open(path, encoding='utf-8') as f:
        for line in f:
            line = line.rstrip('\r\n')
            if not line or line.startswith('#'):
                continue
            query, cookie, answer = line.split('|')
            out.append((query, cookie, answer))
    return out


def environment(query, cookie, extra=None):
    env = dict((k, os.environ[k]) for k in KEEP if k in os.environ)
    env.update(GATEWAY_INTERFACE='CGI/1.1', SERVER_PROTOCOL='HTTP/1.1', REQUEST_METHOD='GET',
               QUERY_STRING=query, HTTP_COOKIE=cookie,
               PATH_TRANSLATED=PAGE.replace(os.sep, '/'))
    if extra:
        env.update(extra)
    return env


def answer_of(output):
    """the page's answer: what follows "ANSWER:" on the line that begins
    with it, or None when the engine printed no such line"""
    text = output.decode('utf-8', 'replace').replace('\r\n', '\n').replace('\r', '\n')
    for line in text.split('\n'):
        if line.startswith('ANSWER:'):
            return line[len('ANSWER:'):]
    return None


def ask(server, query, cookie, extra=None):
    """(exit status, answer); status None when the engine ran out of time"""
    try:
        p = subprocess.run([server], env=environment(query, cookie, extra), timeout=120,
                           stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    except subprocess.TimeoutExpired:
        return None, None
    return p.returncode, answer_of(p.stdout)


def check(server):
    """True when every request has its answer"""
    server = os.path.abspath(server)
    requests = read_requests()
    bad = 0
    for query, cookie, expected in requests:
        status, answer = ask(server, query, cookie)
        if status != 0 or answer != expected:
            bad += 1
            print('cgi: query %r cookie %r' % (query, cookie))
            print('  expected: %s' % expected)
            print('  got:      %s%s' % ('no answer' if answer is None else answer, '' if status == 0 else
                                        ' (%s)' % ('no answer in time' if status is None
                                                   else 'exit status %d' % status)))
    # bytes that are not text in any locale's encoding, where the system
    # lets a variable hold them
    if os.name == 'posix':
        status, answer = ask(server, 'a=b', '', {b'OXTB7_NOT_TEXT': b'caf\xc3\xa9 \xff\xfe'})
        if status != 0 or answer != 'a%3Db%3B':
            bad += 1
            print('cgi: with a variable in the environment that is not text: %s'
                  % ('no answer in time' if status is None else
                     'exit status %d, answer %r' % (status, answer)))
    print('cgi: %d of %d requests answered as expected' % (len(requests) - min(bad, len(requests)),
                                                         len(requests)))
    return bad == 0


if __name__ == '__main__':
    if len(sys.argv) != 2 or not os.path.isfile(sys.argv[1]):
        print(__doc__)
        sys.exit(2)
    sys.exit(0 if check(sys.argv[1]) else 1)
