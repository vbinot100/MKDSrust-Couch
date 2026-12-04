# SPDX-License-Identifier: GPL-3.0-or-later
import unittest
from pathlib import Path
from steam_shortcut import HEADER, add_shortcut, parse, string, number


class ShortcutTest(unittest.TestCase):
    def setUp(self):
        self.path = Path('/home/deck/My Games/MKDSrust-Couch/play-couch.sh')
        self.empty = HEADER + b'\x08\x08'

    def test_empty_and_idempotent(self):
        data = add_shortcut(self.empty, self.path)
        entries, _ = parse(data)
        self.assertEqual(len(entries), 1)
        self.assertEqual(add_shortcut(data, self.path), data)

    def test_preserve_other_entries_bytes(self):
        entry = b'\0' + b'7\0' + number('appid', 12345) + string('AppName', 'Other Game') + string('Exe', '/home/deck/other') + b'\0tags\0\x01' + b'0\0Favourite\0\x08\x08'
        raw = HEADER + entry + b'\x08\x08'
        data = add_shortcut(raw, self.path)
        self.assertTrue(data.startswith(HEADER + entry))
        self.assertEqual([e[0] for e in parse(data)[0]], [b'7', b'8'])

    def test_bad_vdf_refused(self):
        for raw in (b'', b'not vdf', HEADER + b'\x99', HEADER + b'\x08garbage'):
            with self.assertRaises((ValueError, IndexError)):
                add_shortcut(raw, self.path)

    def test_unusual_path_refused(self):
        with self.assertRaises(ValueError):
            add_shortcut(self.empty, Path('/tmp/a"b'))

    def test_single_terminator(self):
        data = add_shortcut(HEADER + b'\x08', self.path)
        self.assertEqual(len(parse(data)[0]), 1)

    def test_duplicate_executable_preserved(self):
        entry = b'\0' + b'0\0' + string('AppName', 'My renamed game') + string('Exe', str(self.path)) + b'\x08'
        raw = HEADER + entry + b'\x08\x08'
        self.assertEqual(add_shortcut(raw, self.path), raw)


if __name__ == '__main__':
    unittest.main()
