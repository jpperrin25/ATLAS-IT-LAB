"""Unit tests for the fail-closed read-only MCP inventory mapping."""
import unittest
from unittest.mock import patch
import subprocess
from atlas_status import classify, matched_key, parse_running, topology, status, last_validation


class AtlasMcpTests(unittest.TestCase):
    def test_inventory_ignores_non_atlas_vms(self):
        raw = '"ATLAS-GW" {one}\n"personal-vm" {two}\n"ATLAS-SRV-FRESH" {three}\n'
        self.assertEqual(parse_running(raw), {"ATLAS-GW", "ATLAS-SRV-FRESH"})

    def test_mixed_labs_fail_closed(self):
        self.assertEqual(classify({"ATLAS-GW", "ATLAS-SRV-FRESH"}), "mixed_conflict")
        self.assertEqual(classify({"ATLAS-GW", "ATLAS-SRV"}), "validated")
        self.assertEqual(classify({"ATLAS-GW-FRESH"}), "fresh")
        self.assertEqual(classify(set()), "off")

    def test_fresh_client_is_observed_and_conflicts_with_normal(self):
        raw = '"ATLAS-CLI-FRESH" {three}\n'
        self.assertEqual(parse_running(raw), {"ATLAS-CLI-FRESH"})
        self.assertEqual(classify({"ATLAS-CLI-FRESH"}), "fresh")
        self.assertEqual(classify({"ATLAS-CLI-FRESH", "ATLAS-GW"}), "mixed_conflict")
        fake = subprocess.CompletedProcess(['VBoxManage'], 0, stdout=raw, stderr='')
        with patch('atlas_status.subprocess.run', return_value=fake), patch('atlas_status.probe', return_value='host_identity_verified') as probe:
            result = status()
            self.assertEqual(len(result['machines']), 6)
            self.assertEqual(sum(m['running'] for m in result['machines']), 1)
            probe.assert_called_once()
            self.assertEqual(probe.call_args.args[0], '192.168.56.20')
            self.assertEqual(probe.call_args.args[1].name, 'atlas_it_lab_fresh_known_hosts')

    def test_match_only_exact_host_ed25519(self):
        self.assertTrue(matched_key("192.168.56.30", "192.168.56.30 ssh-ed25519 sample", "192.168.56.30 ssh-ed25519 sample"))
        self.assertFalse(matched_key("192.168.56.30", "192.168.56.30 ssh-ed25519 sample", "192.168.56.30 ssh-ed25519 different"))
        self.assertFalse(matched_key("192.168.56.30", "192.168.56.10 ssh-ed25519 sample", "192.168.56.30 ssh-ed25519 sample"))

    def test_mixed_runtime_never_probes_an_identity(self):
        fake = subprocess.CompletedProcess(['VBoxManage'], 0,
            stdout='"ATLAS-GW" {one}\n"ATLAS-SRV-FRESH" {two}\n', stderr='')
        with patch('atlas_status.subprocess.run', return_value=fake), patch('atlas_status.probe') as probe:
            result = status()
            self.assertEqual(result['lab_mode'], 'mixed_conflict')
            probe.assert_not_called()
            self.assertTrue(all(m['ssh_host_identity'] == 'skipped_mixed_lab'
                                for m in result['machines'] if m['running']))

    def test_virtualbox_unavailable_fails_closed(self):
        with patch('atlas_status.subprocess.run', side_effect=OSError()), patch('atlas_status.probe') as probe:
            result = status()
            self.assertEqual(result['lab_mode'], 'unknown')
            self.assertEqual(result['machines'], [])
            probe.assert_not_called()

    def test_evidence_stays_historical(self):
        result = last_validation()
        self.assertEqual(result['kind'], 'historical_evidence_not_live')
        self.assertIn('Azure', result['backup'])
        self.assertIn('changed=0', result['fresh_reconstruction'])

    def test_demo_topology_is_not_production(self):
        result = topology()
        self.assertEqual(result["scope"], "personal_lab")
        self.assertFalse(result["public_port_forwarding_expected"])


if __name__ == '__main__':
    unittest.main()
