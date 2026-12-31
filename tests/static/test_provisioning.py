"""Tests hors VirtualBox : le faux exécutable journalise tous les appels."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
CLI = ROOT / "scripts/lab.sh"


class Provisioning(unittest.TestCase):
    def run_cli(self, *args, registered=""):
        with tempfile.TemporaryDirectory() as directory:
            work = Path(directory)
            log = work / "calls"
            fake = work / "VBoxManage"
            fake.write_text('''#!/usr/bin/env python3
import os,sys
from pathlib import Path
with open(os.environ['VBOX_LOG'],'a') as out:out.write(' '.join(sys.argv[1:])+'\\n')
args=sys.argv[1:]
if args==['list','vms']:print(os.environ.get('VBOX_REGISTERED',''))
elif args[:1]==['getextradata']:print('No value set!')
else:sys.exit(1)
''')
            fake.chmod(0o755)
            env = dict(os.environ, VBOXMANAGE=str(fake), VBOX_LOG=str(log),
                       VBOX_REGISTERED=registered)
            result = subprocess.run(["bash", str(CLI), *args], env=env,
                                    capture_output=True, text=True, timeout=10)
            calls = log.read_text() if log.exists() else ""
            return result, calls

    def test_default_and_provision_without_apply_never_touch_virtualbox(self):
        for args in ((), ("plan",), ("provision", "--profile", "full"),
                     ("start",), ("stop",), ("snapshot",)):
            with self.subTest(args=args):
                result, calls = self.run_cli(*args)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertIn("PLAN", result.stdout)
                self.assertEqual(calls, "")

    def test_invalid_confirmation_fails_before_any_virtualbox_call(self):
        result, calls = self.run_cli("provision", "--apply", "--confirm", "wrong")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(calls, "")

    def test_unknown_profile_is_rejected(self):
        result, calls = self.run_cli("plan", "--profile", "typo")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(calls, "")

    def test_homonymous_unmanaged_vm_is_never_modified(self):
        result, calls = self.run_cli("provision", "--apply", "--confirm", "ATLAS-IT-LAB",
                                    "--template-verified",
                                    registered='"ATLAS-SRV" {00000000-0000-0000-0000-000000000001}')
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn("clonevm", calls)
        self.assertNotIn("modifyvm", calls)
        self.assertNotIn("hostonlyif create", calls)

    def test_source_can_never_be_a_target(self):
        result, calls = self.run_cli("provision", "--template-vm", "ATLAS-SRV",
                                    "--apply", "--confirm", "ATLAS-IT-LAB")
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(calls, "")


if __name__ == "__main__":
    unittest.main()
