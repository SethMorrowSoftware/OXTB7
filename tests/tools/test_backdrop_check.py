#!/usr/bin/env python3
# Copyright (C) 2026 OXTB7 contributors.
#
# This file is part of OXTB7.
#
# OXTB7 is free software; you can redistribute it and/or modify it under
# the terms of the GNU General Public License v3 as published by the Free
# Software Foundation.
#
# OXTB7 is distributed in the hope that it will be useful, but WITHOUT ANY
# WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
# FOR A PARTICULAR PURPOSE.  See the GNU General Public License for more
# details.
#
# You should have received a copy of the GNU General Public License
# along with OXTB7.  If not see <http://www.gnu.org/licenses/>.

"""tools/ci/backdrop_check.py: how it judges what it saw, and that the workflow
runs it (forum p28022: the backdrop covered the task bar, and hid the stacks
behind a dialog).

  python3 -m unittest discover -s tests/tools
"""

import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, 'tools', 'ci'))

import backdrop_check as bdc  # noqa: E402

SHOWN = (bdc.COVERS, ['BELOW', 'SKIP_PAGER', 'SKIP_TASKBAR'], True)
GOOD = {step: None if step == 'taken away' else SHOWN for step in bdc.STEPS}


def failed(seen):
    return [what for ok, what, _ in bdc.judge(seen) if not ok]


class JudgeTest(unittest.TestCase):
    def test_an_ordinary_window_below_all_passes(self):
        self.assertEqual(failed(GOOD), [])

    def test_a_full_screen_window_fails(self):
        # what the engine put up before, in 7.4.5
        before = ((0, 0, 100, 100), ['BELOW', 'FULLSCREEN', 'SKIP_PAGER', 'SKIP_TASKBAR'], True)
        self.assertEqual(len(failed(dict(GOOD, **{'another colour': before}))), 2)

    def test_exactly_the_screen_fails(self):
        # openbox takes that for a full screen window too
        same = ((0, 0, bdc.WIDTH, bdc.HEIGHT), SHOWN[1], True)
        self.assertEqual(len(failed(dict(GOOD, set=same))), 1)

    def test_a_missing_or_a_left_over_backdrop_fails(self):
        self.assertEqual(len(failed(dict(GOOD, set=None))), 4)
        self.assertEqual(len(failed(dict(GOOD, **{'taken away': SHOWN}))), 1)
        self.assertEqual(len(failed({'error': 'x'})), 1)

    def test_which_window_is_the_backdrop(self):
        stacks = [7, 8]
        rect = (100, 100, 400, 300)
        self.assertIsNone(bdc.backdrop_of([(1, (0, 0, 1, 1)), (7, rect), (8, rect)], stacks))
        self.assertEqual(bdc.backdrop_of([(5, bdc.COVERS), (7, rect), (8, rect)], stacks), (5, bdc.COVERS, True))
        self.assertEqual(bdc.backdrop_of([(7, rect), (5, bdc.COVERS), (8, rect)], stacks), (5, bdc.COVERS, False))

    def test_the_script_knows_the_steps(self):
        with open(bdc.SCRIPT, encoding='utf-8') as f:
            script = f.read()
        for step in bdc.STEPS:
            self.assertIn('"%s"' % step, script)


class WorkflowTest(unittest.TestCase):
    def test_workflow_runs_the_check(self):
        with open(os.path.join(ROOT, '.github/workflows/build-linux.yml'), encoding='utf-8') as f:
            self.assertIn('tools/ci/backdrop_check.py', f.read())


if __name__ == '__main__':
    unittest.main()
