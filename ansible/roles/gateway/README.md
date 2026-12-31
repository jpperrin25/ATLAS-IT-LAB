# gateway

Applies IPv4 forwarding only on the dedicated V3 gateway after the scoped
forwarding firewall was verified (default drop). IPv6 forwarding is disabled.
Interfaces and default routes must be configured and verified before Ansible;
nothing modifies VirtualBox or host networking. Never run on historical VMs.
