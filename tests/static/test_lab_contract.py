"""Contrats statiques de préparation ; aucune connexion à une machine."""
import ipaddress
from pathlib import Path
import unittest

import yaml

ROOT = Path(__file__).resolve().parents[2]
ROLES = ("common", "nginx", "dns", "firewall", "monitoring", "backup")


def load(relative):
    return yaml.safe_load((ROOT / relative).read_text(encoding="utf-8"))


class LabContract(unittest.TestCase):
    def test_profiles_keep_ubuntu_host_out_of_ansible(self):
        network = load("ansible/vars/lab.yml")
        for profile in ("light", "full"):
            groups = load(f"ansible/inventories/{profile}/hosts.yml")
            children = groups["all"]["children"]["lab"]["children"]
            self.assertEqual(children["atlas_servers"]["hosts"], {
                "atlas_srv": {"ansible_host": "192.168.56.10"}})
            clients = children["atlas_clients"]["hosts"]
            expected = {} if profile == "light" else {
                "atlas_cli": {"ansible_host": "192.168.56.20"}}
            self.assertEqual(clients, expected)
            self.assertEqual(children["atlas_servers"]["hosts"]["atlas_srv"]["ansible_host"],
                             network["atlas_srv_address"])
            if profile == "full":
                self.assertEqual(clients["atlas_cli"]["ansible_host"],
                                 network["atlas_cli_address"])
            budget = load(f"ansible/inventories/{profile}/group_vars/all.yml")
            vm_ram = budget["atlas_srv_memory_mib"] + budget["atlas_cli_memory_mib"]
            self.assertGreaterEqual(budget["atlas_min_host_available_mib"] - vm_ram, 2048)

    def test_network_has_distinct_addresses_and_no_public_forwarding(self):
        data = load("ansible/vars/lab.yml")
        network = ipaddress.ip_network(data["atlas_lab_cidr"])
        addresses = [data[k] for k in (
            "atlas_hostonly_host_address", "atlas_srv_address", "atlas_cli_address")]
        self.assertEqual(len(set(addresses)), 3)
        for address in addresses:
            self.assertIn(ipaddress.ip_address(address), network)
            self.assertNotIn(ipaddress.ip_address(address), (
                network.network_address, network.broadcast_address))
        self.assertEqual(data["atlas_port_forwarding"], [])
        self.assertFalse(data["atlas_bridged_enabled"])
        self.assertTrue(data["atlas_nat_enabled"])
        self.assertEqual(data["atlas_prefix_length"], network.prefixlen)

    def test_preparation_does_not_run_tasks_or_collect_facts(self):
        play, = load("ansible/playbooks/lab.yml")
        self.assertEqual(play["hosts"], "atlas_servers")
        self.assertEqual(play["roles"], list(ROLES))
        self.assertFalse(play["gather_facts"])
        self.assertFalse(play["become"])
        for path in (ROOT / "ansible/roles").glob("*/tasks/main.yml"):
            self.assertEqual(yaml.safe_load(path.read_text()), [], str(path))

    def test_each_prepared_role_has_documented_defaults(self):
        for role in ROLES:
            with self.subTest(role=role):
                defaults = load(f"ansible/roles/{role}/defaults/main.yml")
                self.assertTrue(defaults, f"Contrat de variables manquant : {role}")
                self.assertTrue(all(k.startswith(f"{role}_") for k in defaults))

    def test_firewall_contract_limits_ingress_to_lab(self):
        data = load("ansible/roles/firewall/defaults/main.yml")
        self.assertEqual(data.get("firewall_input_policy"), "drop")
        self.assertEqual(data.get("firewall_forward_policy"), "drop")
        self.assertEqual(data.get("firewall_allowed_sources"), ["{{ atlas_lab_cidr }}"])
        self.assertEqual(data.get("firewall_tcp_ports"), [22, 53, 80])
        self.assertEqual(data.get("firewall_udp_ports"), [53])
        self.assertEqual(data.get("firewall_ipv6_input_policy"), "drop")


if __name__ == "__main__":
    unittest.main()
