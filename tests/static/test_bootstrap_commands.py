import importlib.util
from pathlib import Path
import unittest

spec = importlib.util.spec_from_file_location('bootstrap_commands', Path(__file__).resolve().parents[2] / 'scripts/virtualbox/bootstrap-commands.py')
mod = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mod)


class BootstrapCommandTests(unittest.TestCase):
    def client(self):
        return {'name': 'ATLAS-CLI', 'hardwareuuid': '00112233-4455-6677-8899-aabbccddeeff',
                'nic1': 'hostonly', 'hostonlyadapter1': 'vboxnet0', 'macaddress1': '080027112233',
                'nic2': 'intnet', 'intnet2': 'atlas-client-lan', 'macaddress2': '080027445566',
                **{f'nic{i}': 'none' for i in range(3, 9)}}

    def test_client_command_not_mutating(self):
        command = mod.build('ATLAS-CLI', self.client())
        self.assertIn('--expected-uuid 33221100-5544-7766-8899-aabbccddeeff', command)
        self.assertIn('--client-mac 080027445566', command)
        self.assertIn('--hostonly-mac 080027112233', command)
        self.assertNotIn('--apply', command)

    def test_rejects_unexpected_topology(self):
        info = self.client()
        info['nic3'] = 'nat'
        with self.assertRaises(ValueError):
            mod.build('ATLAS-CLI', info)
        info = self.client()
        info['intnet2'] = 'other-lan'
        with self.assertRaises(ValueError):
            mod.build('ATLAS-CLI', info)

    def test_rejects_other_vms_and_duplicate_mac(self):
        with self.assertRaises(ValueError):
            mod.build('vm-client', self.client())
        info = self.client()
        info['macaddress2'] = info['macaddress1']
        with self.assertRaises(ValueError):
            mod.build('ATLAS-CLI', info)
