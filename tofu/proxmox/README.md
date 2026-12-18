# tofu/proxmox

Verwaltet VMs und LXC-Container im Cluster pve-cluster (tick, trick).

- `imports.tf`: Import der bestehenden Maschinen (Stand 2026-12-18).
- `vms.tf`, `lxc.tf`: entstehen aus `tofu plan -generate-config-out=generated.tf`.

Wichtig nach dem Generieren:

- VMs/LXCs unter Proxmox-HA (vm:238, vm:8002, vm:8003, ct:248) können den Node
  wechseln. Dort `lifecycle { ignore_changes = [node_name] }` setzen, sonst will
  OpenTofu sie zurückmigrieren.
- Für alles Wichtige `lifecycle { prevent_destroy = true }` setzen.
- Ziel ist ein `tofu plan` ohne Änderungen. Erst dann wird hier etwas geändert.
