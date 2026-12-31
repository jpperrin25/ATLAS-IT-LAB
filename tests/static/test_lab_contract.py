"""Contrats statiques V2 : aucune connexion réelle à une VM."""
import ipaddress
from pathlib import Path
import subprocess
import unittest
import yaml

ROOT = Path(__file__).resolve().parents[2]
ROLES = ("common", "users", "ssh", "nginx", "dns", "firewall", "gateway", "monitoring", "backup", "client")

def load(relative):
    return yaml.safe_load((ROOT / relative).read_text(encoding="utf-8"))

class LabContract(unittest.TestCase):
    def test_profiles_keep_ubuntu_host_out_of_ansible(self):
        for profile in ("light", "full"):
            base = f"ansible/inventories/{profile}"
            children = load(f"{base}/hosts.yml")["all"]["children"]["lab"]["children"]
            self.assertEqual(children["atlas_servers"]["hosts"], {"atlas-srv": {}})
            self.assertEqual(children["atlas_clients"]["hosts"], {} if profile == "light" else {"atlas-cli": {}})
            self.assertEqual(load(f"{base}/host_vars/atlas-srv.yml")["ansible_host"], "192.168.56.10")
            if profile == "full":
                self.assertEqual(load(f"{base}/host_vars/atlas-cli.yml")["ansible_host"], "192.168.56.20")
            variables = load(f"{base}/group_vars/all.yml")
            self.assertEqual(variables["ansible_connection"], "ssh")
            self.assertEqual(variables["ansible_user"], "atlasadmin")

    def test_network_has_distinct_addresses_and_no_public_forwarding(self):
        data = load("ansible/vars/lab.yml")
        network = ipaddress.ip_network(data["atlas_lab_cidr"])
        addresses = [data[k] for k in ("atlas_hostonly_host_address", "atlas_srv_address", "atlas_cli_address")]
        self.assertEqual(len(set(addresses)), 3)
        for address in addresses:
            self.assertIn(ipaddress.ip_address(address), network)
            self.assertNotIn(ipaddress.ip_address(address), (network.network_address, network.broadcast_address))
        self.assertEqual(data["atlas_port_forwarding"], [])
        self.assertFalse(data["atlas_bridged_enabled"])
        self.assertTrue(data["atlas_nat_enabled"])

    def test_deployment_mandatory_guards_precede_all_roles(self):
        play, = load("ansible/site.yml")
        self.assertEqual(play["hosts"], "lab")
        self.assertFalse(play["gather_facts"])
        self.assertEqual(play["serial"], 1)
        self.assertTrue(play["become"])
        self.assertEqual([x["role"] for x in play["roles"]], list(ROLES))
        guards = play["pre_tasks"]
        self.assertTrue(all("always" in x["tags"] for x in guards))
        conditions = " ".join(guards[0]["ansible.builtin.assert"]["that"])
        for value in ("ATLAS-IT-LAB", "atlas-srv", "atlas-cli", "192.168.56.10", "192.168.56.20", "atlasadmin"):
            self.assertIn(value, conditions)
        self.assertIn("/etc/atlas-it-lab/managed", str(guards))
        self.assertIn("Debian", str(guards))
        for alias in ("site", "lab"):
            self.assertEqual(load(f"ansible/playbooks/{alias}.yml")[0]["ansible.builtin.import_playbook"], "../site.yml")

    def test_each_role_has_tasks_and_documentation(self):
        for role in ROLES:
            with self.subTest(role=role):
                self.assertTrue(load(f"ansible/roles/{role}/tasks/main.yml"))
                self.assertTrue((ROOT / f"ansible/roles/{role}/README.md").stat().st_size)

    def test_firewall_contract_limits_ingress_to_lab(self):
        text = (ROOT / "ansible/roles/firewall/templates/atlas.nft.j2").read_text()
        self.assertIn("policy drop", text)
        self.assertIn("ip saddr {{ atlas_lab_subnet }} tcp dport 22 accept", text)
        self.assertIn("ip saddr {{ atlas_lab_subnet }} tcp dport { 53, 80 } accept", text)
        self.assertIn("ip saddr {{ atlas_lab_subnet }} udp dport 53 accept", text)
        self.assertNotIn("flush ruleset", text)
        self.assertIn("hook forward", text)

    def test_nginx_transition_restarts_wildcard_listener(self):
        handlers = load("ansible/roles/nginx/handlers/main.yml")
        self.assertEqual(handlers[0]["ansible.builtin.command"], "/usr/sbin/nginx -t")
        self.assertEqual(handlers[1]["ansible.builtin.systemd_service"]["state"], "restarted")

    def test_probes_check_atlas_page_identity(self):
        for role in ("monitoring", "client"):
            probe = (ROOT / f"ansible/roles/{role}/templates/probe.sh.j2").read_text()
            self.assertIn("grep -F 'ATLAS IT LAB", probe)

    def test_controller_known_hosts_is_dedicated(self):
        self.assertIn("UserKnownHostsFile=~/.ssh/atlas_it_lab_known_hosts", (ROOT / "ansible/ansible.cfg").read_text())
        self.assertIn("UserKnownHostsFile=", str(load("ansible/site.yml")))

    def test_distinct_known_hosts_file_for_fresh_demonstration(self):
        makefile = (ROOT / "Makefile").read_text()
        recipe = (ROOT / "tests/integration/recipe.sh").read_text()
        play = (ROOT / "ansible/site.yml").read_text()
        self.assertIn("KNOWN_HOSTS ?=", makefile)
        self.assertIn("atlas_known_hosts_file=$(KNOWN_HOSTS)", makefile)
        self.assertIn("atlas_known_hosts_file", play)
        self.assertIn("ATLAS_KNOWN_HOSTS_FILE", recipe)

    def test_controller_config_uses_own_ssh_key_for_deploy_and_recipe(self):
        makefile = (ROOT / "Makefile").read_text()
        recipe = (ROOT / "tests/integration/recipe.sh").read_text()
        example = (ROOT / ".env.example").read_text()
        self.assertIn("SSH_KEY ?=", makefile)
        self.assertIn("ansible_ssh_private_key_file=$(SSH_KEY)", makefile)
        self.assertIn('ATLAS_SSH_KEY="$(SSH_KEY)"', makefile)
        self.assertIn("ATLAS_SSH_KEY:-", recipe)
        self.assertIn("SSH_KEY=", example)
        self.assertIn("KNOWN_HOSTS=", example)

    def test_recipe_reads_private_marker_with_sudo(self):
        self.assertIn("sudo -n cat /etc/atlas-it-lab/managed", (ROOT / "tests/integration/recipe.sh").read_text())

    def test_segmented_recipe_uses_sysctl_absolute_path(self):
        recipe = (ROOT / "tests/integration/recipe.sh").read_text()
        self.assertEqual(recipe.count("$(/usr/sbin/sysctl -n net.ipv4.ip_forward)"), 3)

    def test_gateway_plan_has_separate_data_segments_and_no_guest_nat(self):
        manifest = load("infrastructure/virtualbox/segmented.yml")
        networks = manifest["networks"]
        cidrs = [ipaddress.ip_network(x["cidr"]) for x in networks.values()]
        for i, first in enumerate(cidrs):
            self.assertTrue(all(not first.overlaps(other) for other in cidrs[i+1:]))
        self.assertEqual(set(manifest["machines"]), {"ATLAS-GW", "ATLAS-SRV", "ATLAS-CLI"})
        for name, machine in manifest["machines"].items():
            self.assertEqual(machine["nat"], name == "ATLAS-GW")
            for segment, address in machine["addresses"].items():
                self.assertIn(ipaddress.ip_address(address), ipaddress.ip_network(networks[segment]["cidr"]))
        self.assertEqual(manifest["machines"]["ATLAS-GW"]["addresses"]["servers"], manifest["machines"]["ATLAS-SRV"]["default_gateway"])
        self.assertEqual(manifest["machines"]["ATLAS-GW"]["addresses"]["clients"], manifest["machines"]["ATLAS-CLI"]["default_gateway"])
        self.assertEqual(manifest["state"], "plan-only")

    def test_gateway_make_plan_does_not_execute_virtualbox(self):
        result = subprocess.run(["make", "plan-gateway"], cwd=ROOT, capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("PLAN", result.stdout)
        self.assertIn("ATLAS-GW", result.stdout)
        self.assertIn("ATLAS-SRV", result.stdout)
        self.assertIn("ATLAS-CLI", result.stdout)

    def test_make_plan_is_nonmutating_and_deploy_requires_confirmation(self):
        plan = subprocess.run(["make", "plan", "PROFILE=full"], cwd=ROOT, capture_output=True, text=True)
        self.assertEqual(plan.returncode, 0, plan.stderr)
        self.assertIn("PLAN", plan.stdout)
        self.assertIn("ATLAS-CLI", plan.stdout)
        denied = subprocess.run(["make", "deploy"], cwd=ROOT, capture_output=True, text=True)
        self.assertNotEqual(denied.returncode, 0)
        self.assertIn("CONFIRM", denied.stdout + denied.stderr)

if __name__ == "__main__":
    unittest.main()
