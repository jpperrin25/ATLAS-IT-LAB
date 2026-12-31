#!/usr/bin/env python3
"""Display the segmented lab manifest; never modify VirtualBox."""
from pathlib import Path
import ipaddress
import yaml

root = Path(__file__).resolve().parents[2]
manifest = yaml.safe_load((root / "infrastructure/virtualbox/segmented.yml").read_text())
assert manifest["state"] == "plan-only"
nets = manifest["networks"]
cidrs = [ipaddress.ip_network(n["cidr"]) for n in nets.values()]
assert all(not a.overlaps(b) for i, a in enumerate(cidrs) for b in cidrs[i+1:])
print("PLAN — architecture segmentée (aucune mutation VirtualBox)")
for name, net in nets.items():
    print(f"  {name}: {net['kind']} {net['cidr']} {net.get('name', '')}")
for name, machine in manifest["machines"].items():
    assert machine["nat"] == (name == "ATLAS-GW")
    for segment, address in machine["addresses"].items():
        assert ipaddress.ip_address(address) in ipaddress.ip_network(nets[segment]["cidr"])
    print(f"  {name}: {machine['memory_mib']} Mio / {machine['cpus']} vCPU ; NAT={machine['nat']}")
    print("   " + ", ".join(f"{key}={value}" for key, value in machine["addresses"].items()))
    if "default_gateway" in machine:
        print(f"    route par défaut -> {machine['default_gateway']}")
print(f"Seuil proposé RAM disponible hôte : {manifest['minimum_available_host_mib']} Mio")
print("Avant toute création : contrôler routes, DHCP, stockage, UUID, MAC et empreintes des clones.")
print("Les VM historiques sont conservées. Voir docs/architecture/gateway-v3.md.")
