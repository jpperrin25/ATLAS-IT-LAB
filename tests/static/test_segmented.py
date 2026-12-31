"""Gateway V3: contracts and rendered rules, no VM access."""
import unittest
import subprocess
from pathlib import Path
import yaml
from jinja2 import Environment, StrictUndefined

ROOT = Path(__file__).resolve().parents[2]

def load(path):
    return yaml.safe_load((ROOT / path).read_text())

class Segmented(unittest.TestCase):
    def test_segmented_recipe_plan_does_not_connect(self):
        plan = subprocess.run(["make", "test", "PROFILE=segmented"], cwd=ROOT, capture_output=True, text=True)
        self.assertEqual(plan.returncode, 0, plan.stderr)
        self.assertIn("PLAN", plan.stdout)
        self.assertIn("gateway", plan.stdout)
        self.assertIn("DNS", plan.stdout)

    def test_inventory_matches_manifest(self):
        manifest = load("infrastructure/virtualbox/segmented.yml")
        groups = load("ansible/inventories/segmented/hosts.yml")["all"]["children"]["lab"]["children"]
        self.assertEqual(set(groups), {"atlas_gateways","atlas_servers","atlas_clients"})
        for machine, spec in manifest["machines"].items():
            host = machine.lower()
            vals = load(f"ansible/inventories/segmented/host_vars/{host}.yml")
            self.assertEqual(vals["ansible_host"], spec["addresses"]["management"])
            self.assertEqual(vals["atlas_addresses"], spec["addresses"])
            self.assertEqual(vals.get("atlas_expected_gateway"), spec.get("default_gateway"))

    def render_firewall(self, groups):
        env = Environment(undefined=StrictUndefined)
        template = env.from_string((ROOT / "ansible/roles/firewall/templates/atlas.nft.j2").read_text())
        return template.render(group_names=groups, atlas_lab_subnet="192.168.56.0/24", atlas_segmented=True,
            atlas_mgmt_iface="enp0s8", atlas_wan_iface="enp0s3", atlas_server_iface="enp0s9", atlas_client_iface="enp0s10",
            atlas_server_network="192.168.77.0/24", atlas_client_network="192.168.78.0/24",
            atlas_server_service_ip="192.168.77.10", atlas_client_service_ip="192.168.78.20")

    def test_gateway_only_routes_allowed_flows_with_wan_nat(self):
        text = self.render_firewall(["atlas_gateways"])
        self.assertIn('iifname "enp0s8" ip saddr 192.168.56.1 tcp dport 22 accept', text)
        self.assertIn('iifname "enp0s10" oifname "enp0s9" ip saddr 192.168.78.0/24 ip daddr 192.168.77.10 tcp dport { 53, 80 } accept', text)
        self.assertIn('oifname "enp0s3" ip saddr { 192.168.77.0/24, 192.168.78.0/24 } masquerade', text)
        self.assertIn('hook forward priority 0; policy drop;', text)
        self.assertNotIn('iifname "enp0s3" tcp dport 22 accept', text)

    def test_server_and_client_do_not_nat_or_forward(self):
        server = self.render_firewall(["atlas_servers"])
        client = self.render_firewall(["atlas_clients"])
        for text in (server, client):
            self.assertNotIn("masquerade", text)
            self.assertIn("hook forward priority 0; policy drop;", text)
        self.assertIn('iifname "enp0s9" ip saddr { 192.168.77.0/24, 192.168.78.0/24 } tcp dport { 53, 80 } accept', server)
        self.assertNotIn('tcp dport { 53, 80 }', client)

if __name__ == "__main__":
    unittest.main()
