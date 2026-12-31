"""Read-only, argument-free observability for the dedicated ATLAS lab.

No SSH authentication, sudo, arbitrary host, path, command, or file access.
"""
from datetime import datetime, timezone
from pathlib import Path
import re
import subprocess

VALIDATED = {"ATLAS-GW": "192.168.56.30", "ATLAS-SRV": "192.168.56.10", "ATLAS-CLI": "192.168.56.20"}
FRESH = {"ATLAS-GW-FRESH": "192.168.56.30", "ATLAS-SRV-FRESH": "192.168.56.10", "ATLAS-CLI-FRESH": "192.168.56.20"}
ALL = VALIDATED | FRESH


def parse_running(output: str) -> set[str]:
    found = re.findall(r'^"([^"\n]+)" \{[^{}\n]+\}$', output, re.MULTILINE)
    return set(found) & ALL.keys()


def classify(names: set[str]) -> str:
    if names & VALIDATED.keys() and names & FRESH.keys():
        return "mixed_conflict"
    if names & VALIDATED.keys():
        return "validated"
    if names & FRESH.keys():
        return "fresh"
    return "off"


def matched_key(address: str, expected: str, observed: str) -> bool:
    def keys(text: str) -> set[str]:
        result = set()
        for line in text.splitlines():
            parts = line.split()
            if len(parts) >= 3 and address in parts[0].split(",") and parts[1] == "ssh-ed25519":
                result.add(parts[2])
        return result
    first, second = keys(expected), keys(observed)
    return len(first) == 1 and first == second


def probe(address: str, trust: Path) -> str:
    try:
        expected = trust.read_text(encoding="utf-8")
        result = subprocess.run(["/usr/bin/ssh-keyscan", "-T", "2", "-t", "ed25519", address],
                                capture_output=True, text=True, timeout=4, check=False)
    except (OSError, subprocess.TimeoutExpired, UnicodeError):
        return "unknown"
    if not result.stdout.strip():
        return "unreachable"
    return "host_identity_verified" if matched_key(address, expected, result.stdout) else "identity_not_verified"


def status() -> dict:
    stamp = datetime.now(timezone.utc).isoformat()
    try:
        result = subprocess.run(["/usr/bin/VBoxManage", "list", "runningvms"],
                                capture_output=True, text=True, timeout=5, check=True)
    except (OSError, subprocess.SubprocessError):
        return {"observed_at": stamp, "lab_mode": "unknown", "machines": [], "error": "virtualbox_unavailable"}
    active = parse_running(result.stdout)
    mode = classify(active)
    filename = "atlas_it_lab_fresh_known_hosts" if mode == "fresh" else "atlas_it_lab_known_hosts"
    trust = Path.home() / ".ssh" / filename
    rows = []
    for vm, address in ALL.items():
        running = vm in active
        check = "not_running" if not running else "skipped_mixed_lab" if mode == "mixed_conflict" else probe(address, trust)
        rows.append({"vm": vm, "running": running, "management_ip": address, "ssh_host_identity": check})
    return {"observed_at": stamp, "lab_mode": mode, "machines": rows,
            "scope": "VM power state and SSH public host identity only; not a live HTTP/DNS/backup health check"}


def topology() -> dict:
    return {"scope": "personal_lab", "controller": "192.168.56.1", "management": "192.168.56.0/24",
            "server_lan": "192.168.77.0/24", "client_lan": "192.168.78.0/24",
            "gateway_management": "192.168.56.30", "server_service": "192.168.77.10", "client_data": "192.168.78.20",
            "permitted_lab_flows": ["management SSH from controller", "client to server DNS/HTTP", "limited outbound NAT via gateway"],
            "public_port_forwarding_expected": False, "warning": "Never run validated and fresh topologies simultaneously."}


def last_validation() -> dict:
    return {"date": "2026-12-31", "kind": "historical_evidence_not_live",
            "gateway_server_client": "Ansible deployed with zero changes on repeat",
            "network": "management SSH, routed client DNS/HTTP and blocked direct data-LAN SSH verified",
            "backup": "local and Azure off-site encrypted Restic copies restored; matching SHA256; local configuration permissions verified",
            "fresh_reconstruction": "gateway, server and client rebuilt together from bootstrap, all repeat changed=0, network recipe passed, reset to bootstrap snapshots",
            "incidents": ["web service outage", "DNS service outage", "synthetic file loss"],
            "limitations": ["not production", "no WAN-origin external probe", "no third-party full reconstruction", "no continuous Azure replication"],
            "evidence": "docs/evidence/2026-12-31-recette-v3.md"}
