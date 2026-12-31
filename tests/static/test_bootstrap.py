"""Offline argument and plan checks; never invokes --apply past its first guard."""
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "scripts/bootstrap/guest-bootstrap.sh"


class BootstrapTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.key = Path(self.temp.name) / "controller.pub"
        # Ephemeral test fixture only, generated outside the workspace.
        subprocess.run(["ssh-keygen", "-q", "-t", "ed25519", "-N", "",
                        "-f", str(self.key.with_suffix(""))], check=True)
        self.args = ["--hostname", "atlas-srv", "--expected-uuid",
                     "12345678-1234-1234-1234-123456789abc", "--nat-mac",
                     "080027112233", "--hostonly-mac", "080027445566",
                     "--public-key-file", str(self.key)]

    def run_script(self, *extra, args=None):
        return subprocess.run(["bash", str(SCRIPT), *(self.args if args is None else args),
                               *extra], text=True, capture_output=True, timeout=5)

    def test_default_plan_does_not_inspect_or_mutate_host(self):
        result = self.run_script()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("PLAN atlas-srv", result.stdout)
        self.assertIn("192.168.56.10/24", result.stdout)
        self.assertIn("Aucune modification", result.stdout)

    def test_client_plan(self):
        args = self.args.copy()
        args[1] = "atlas-cli"
        self.assertIn("192.168.56.20/24", self.run_script(args=args).stdout)

    def test_segmented_gateway_requires_four_distinct_macs(self):
        args = self.args.copy()
        args[1] = "atlas-gw"
        result = self.run_script("--segmented", "--server-mac", "080027778899",
                                 "--client-mac", "080027aabbcc", args=args)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("192.168.56.30/24", result.stdout)
        self.assertIn("192.168.77.254/24", result.stdout)
        self.assertIn("192.168.78.254/24", result.stdout)
        self.assertNotEqual(self.run_script("--segmented", "--server-mac", "080027112233",
                                            "--client-mac", "080027aabbcc", args=args).returncode, 0)

    def test_segmented_server_and_client_have_no_nat_and_use_gateway(self):
        for host, flag, address, gateway in (
            ("atlas-srv", "--server-mac", "192.168.77.10/24", "192.168.77.254"),
            ("atlas-cli", "--client-mac", "192.168.78.20/24", "192.168.78.254"),
        ):
            args = self.args.copy()
            args[1] = host
            del args[4:6]
            result = self.run_script("--segmented", flag, "080027778899", args=args)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn(address, result.stdout)
            self.assertIn(gateway, result.stdout)
            self.assertNotIn("NAT=080027", result.stdout)
            self.assertNotEqual(self.run_script("--segmented", "--nat-mac", "080027112233",
                                                flag, "080027778899", args=args).returncode, 0)

    def test_refuses_apply_without_confirmation_before_any_operations(self):
        result = self.run_script("--apply")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("--confirm ATLAS-IT-LAB requis", result.stderr)

    def test_refuses_noninteractive_apply(self):
        result = self.run_script("--apply", "--confirm", "ATLAS-IT-LAB")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Console locale interactive root", result.stderr)

    def test_bad_arguments_are_refused(self):
        for extra in (("--hostname", "debian-original"), ("--expected-uuid", "UUID"),
                      ("--nat-mac", "080027445566"), ("--admin", "root"),
                      ("--controller-key-fingerprint", "SHA256:wrong"), ("--unknown",)):
            with self.subTest(extra=extra):
                self.assertNotEqual(self.run_script(*extra).returncode, 0)

    def test_private_key_is_refused(self):
        result = self.run_script("--public-key-file", str(self.key.with_suffix("")))
        self.assertNotEqual(result.returncode, 0)

    def test_ssh_policy_check_consumes_entire_output(self):
        # OpenSSH may write more than a pipe buffer after the matching line.
        # Execute the actual check under pipefail with a deterministic producer.
        check = next(line for line in SCRIPT.read_text().splitlines()
                     if line.startswith("sshd -T -C ") and "pubkeyauthentication yes" in line)
        for enabled in ("yes", "no"):
            with self.subTest(enabled=enabled):
                # Stub only the finite output producer, not the policy check.
                harness = f"""set -euo pipefail
admin=atlasadmin; target=atlas-gw
fail() {{ exit 1; }}
sshd() {{
    printf 'pubkeyauthentication {enabled}\\n'
    python3 -c 'print("other setting value\\n" * 10000, end="")'
}}
"""
                result = subprocess.run(["bash", "-c", harness + check], text=True,
                                        capture_output=True, timeout=5)
                self.assertEqual(result.returncode == 0, enabled == "yes", result.stderr)

    def test_syntax(self):
        subprocess.run(["bash", "-n", str(SCRIPT)], check=True)


if __name__ == "__main__":
    unittest.main()
