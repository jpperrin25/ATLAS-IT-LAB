# V2.0 inventories

Light explicitly targets atlas-srv (.10); the Ubuntu controller (.1) is a manual client and is never targeted. Full adds atlas-cli (.20). Dedicated Debian guests use the 192.168.56.0/24 host-only network. host_vars contain public lab IPs; group_vars define SSH transport and the local identity-file path. Public key path, backup settings and confirmation must be supplied locally. No credentials or private keys belong in inventory.

The default inventory/example.yml stays fictitious for safety. Canonical entry point is site.yml; playbooks/site.yml and playbooks/lab.yml remain compatibility imports. Read ../README.md before a confirmed deployment. Syntax-only examples from ansible/:

```
ansible-playbook -i inventories/light/hosts.yml site.yml --syntax-check
ansible-playbook -i inventories/full/hosts.yml site.yml --syntax-check
```
