"""Exercise onboarding without opening apps, accessing accounts or changing MCP settings."""

import runpy
import subprocess
import unittest
from pathlib import Path
from unittest.mock import patch

setup = runpy.run_path(str(Path(__file__).with_name("setup-macrofactor.py")))["main"]
TODAY = "DX MacroFactor Today"
LOG = "DX MacroFactor Log"


class SetupTests(unittest.TestCase):
    def setUp(self):
        self.names = []
        self.opened = []

        def run(cmd, **kwargs):
            if cmd[0] == "open":
                self.opened.append(cmd[1].stem)
                self.names.append(cmd[1].stem)

        self.app = self.enterContext(patch.object(Path, "is_dir", return_value=True))
        self.enterContext(patch.object(Path, "is_file", return_value=True))
        self.enterContext(patch("sys.platform", "darwin"))
        self.enterContext(patch("time.sleep"))
        self.enterContext(
            patch(
                "subprocess.check_output",
                side_effect=lambda *a, **kw: "\n".join(self.names),
            )
        )
        self.run = self.enterContext(patch("subprocess.run", side_effect=run))

    def test_first_run_and_rerun(self):
        setup()
        setup()
        self.assertEqual(self.opened, [TODAY, LOG])
        self.run.assert_called_with(
            [Path.home() / ".local/bin/macrofactor", "today"],
            stdout=subprocess.DEVNULL,
            check=True,
        )

    def test_partial_sync(self):
        self.names.append(LOG)
        setup()
        self.assertEqual(self.opened, [TODAY])

    def test_missing_app(self):
        self.app.return_value = False
        with self.assertRaisesRegex(SystemExit, "Install"):
            setup()
        self.run.assert_not_called()

    def test_duplicate(self):
        self.names.extend([TODAY, TODAY])
        with self.assertRaisesRegex(SystemExit, "Multiple"):
            setup()
        self.assertFalse(self.opened)

    def test_cancelled_import(self):
        self.run.side_effect = None
        with self.assertRaisesRegex(SystemExit, "Still waiting"):
            setup()
        self.assertEqual(self.run.call_args.args[0][0], "open")

    def test_failed_read(self):
        self.names.extend([TODAY, LOG])
        self.run.side_effect = [None, subprocess.CalledProcessError(1, "today")]
        with self.assertRaises(subprocess.CalledProcessError):
            setup()


if __name__ == "__main__":
    unittest.main()
