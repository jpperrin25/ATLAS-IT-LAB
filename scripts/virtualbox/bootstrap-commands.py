#!/usr/bin/env python3
"""Read exact dedicated VirtualBox VM metadata; print console bootstrap plans only."""
import argparse
import re
import shlex
import subprocess
import sys
import uuid

LAYOUTS = {
    'ATLAS-GW': [('nat', '', 'nat'), ('hostonly', 'vboxnet0', 'hostonly'),
                 ('intnet', 'atlas-server-lan', 'server'), ('intnet', 'atlas-client-lan', 'client')],
    'ATLAS-SRV': [('hostonly', 'vboxnet0', 'hostonly'), ('intnet', 'atlas-server-lan', 'server')],
    'ATLAS-CLI': [('hostonly', 'vboxnet0', 'hostonly'), ('intnet', 'atlas-client-lan', 'client')],
}


def build(name, info):
    if name not in LAYOUTS or info.get('name') != name:
        raise ValueError('VM non autorisée ou identité inattendue')
    layout = LAYOUTS[name]
    hardware = uuid.UUID(info['hardwareuuid'])
    if hardware.int == 0:
        raise ValueError('UUID invalide')
    dmi = uuid.UUID(bytes_le=hardware.bytes)
    opts = ['bash', '/mnt/guest-bootstrap.sh', '--segmented', '--hostname', name.lower(),
            '--expected-uuid', str(dmi)]
    used = set()
    for i, (kind, network, role) in enumerate(layout, 1):
        if info.get(f'nic{i}') != kind:
            raise ValueError(f'{name}: NIC{i} inattendue')
        field = f'hostonlyadapter{i}' if kind == 'hostonly' else f'intnet{i}'
        if network and info.get(field) != network:
            raise ValueError(f'{name}: réseau NIC{i} inattendu')
        mac = info.get(f'macaddress{i}', '').lower()
        if not re.fullmatch('[0-9a-f]{12}', mac) or mac in used:
            raise ValueError(f'{name}: MAC invalide ou dupliquée')
        used.add(mac)
        opts.extend([f'--{role}-mac', mac])
    if any(info.get(f'nic{i}', 'none') != 'none' for i in range(len(layout) + 1, 9)):
        raise ValueError(f'{name}: carte supplémentaire non autorisée')
    opts.extend(['--public-key-file', '/mnt/controller.pub'])
    return shlex.join(opts)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('vm', nargs='?', choices=LAYOUTS, help='Une VM ou les trois')
    args = parser.parse_args()
    plans = []
    try:
        for name in [args.vm] if args.vm else LAYOUTS:
            raw = subprocess.check_output(['VBoxManage', 'showvminfo', name, '--machinereadable'], text=True, timeout=10)
            info = dict(re.findall(r'^([A-Za-z0-9]+)="([^"\n]*)"$', raw, re.MULTILINE))
            plans.append((name, build(name, info)))
    except (ValueError, KeyError, OSError, subprocess.SubprocessError) as exc:
        print(f'REFUS : {exc}', file=sys.stderr)
        return 1
    for name, plan in plans:
        print(f'\n# {name} : comparer UUID DMI en console et les MAC ; corriger si endian différent.\n{plan}')
    print('\n# Aucun changement. Après vérification à la console root du clone neuf uniquement, ajouter --apply --confirm ATLAS-IT-LAB.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
