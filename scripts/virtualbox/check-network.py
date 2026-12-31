"""Contrôle en lecture seule DHCP/routes avant création ou réutilisation host-only."""
import ipaddress
import json
import subprocess
import sys

state, interface = sys.argv[1:]
lab = ipaddress.ip_network("192.168.56.0/24")
for block in sys.stdin.read().strip().split("\n\n"):
    fields = dict(line.split(":", 1) for line in block.splitlines() if ":" in line)
    fields = {k.strip(): v.strip() for k, v in fields.items()}
    ip = fields.get("Dhcpd IP")
    if ip and ipaddress.ip_address(ip) in lab:
        if state == "absent":
            sys.exit("DHCP hérité sans interface : réconcilier manuellement avant création")
        if fields.get("NetworkName") != f"HostInterfaceNetworking-{interface}":
            sys.exit("DHCP sur un autre réseau : conflit")
        low, high = fields.get("LowerIPAddress"), fields.get("UpperIPAddress")
        if not low or not high:
            sys.exit("Plage DHCP inconnue")
        for fixed in ("192.168.56.1", "192.168.56.10", "192.168.56.20"):
            if int(ipaddress.ip_address(low)) <= int(ipaddress.ip_address(fixed)) <= int(ipaddress.ip_address(high)):
                sys.exit("DHCP recouvrant une adresse statique")
routes = json.loads(subprocess.check_output(["ip", "-j", "-4", "route", "show", "table", "all"]))
for route in routes:
    dst = route.get("dst")
    if dst and dst != "default" and dst != "0.0.0.0/0":
        if ipaddress.ip_network(dst, strict=False).overlaps(lab) and route.get("dev") != interface:
            sys.exit("Route IPv4 en conflit avec le laboratoire")
