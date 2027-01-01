# Import der bestehenden VMs und LXCs (Stand Bestandsaufnahme 2026-12-18).
# Ablauf (siehe docs iac/opentofu.md):
#   1. Bei Templates mit NODE den echten Node eintragen.
#   2. tofu plan -generate-config-out=generated.tf
#   3. generated.tf prüfen, in vms.tf / lxc.tf übernehmen, bis tofu plan nur noch Importe zeigt.
#   4. tofu apply (importiert nur, ändert nichts an den Maschinen).

# ---- VMs ----
import {
  to = proxmox_virtual_environment_vm.homeassistant
  id = "trick/238"
}

import {
  to = proxmox_virtual_environment_vm.vmdocker
  id = "tick/8002"
}

import {
  to = proxmox_virtual_environment_vm.proxmox_backup_server
  id = "tick/8003"
}

import {
  to = proxmox_virtual_environment_vm.mick
  id = "tick/10010"
}

import {
  to = proxmox_virtual_environment_vm.mack
  id = "trick/10011"
}

import {
  to = proxmox_virtual_environment_vm.ubuntu_cloud
  id = "NODE/5000"
}

import {
  to = proxmox_virtual_environment_vm.debian_13_cloud
  id = "NODE/5001"
}

# ---- LXC-Container ----
import {
  to = proxmox_virtual_environment_container.victor
  id = "tick/10032"
}

import {
  to = proxmox_virtual_environment_container.thomas
  id = "tick/10062"
}

import {
  to = proxmox_virtual_environment_container.pammy
  id = "tick/10071"
}

import {
  to = proxmox_virtual_environment_container.newton
  id = "tick/10240"
}

import {
  to = proxmox_virtual_environment_container.primus
  id = "tick/10074"
}

import {
  to = proxmox_virtual_environment_container.pihole
  id = "trick/248"
}

import {
  to = proxmox_virtual_environment_container.frieda
  id = "trick/10031"
}

import {
  to = proxmox_virtual_environment_container.millie
  id = "trick/10042"
}

import {
  to = proxmox_virtual_environment_container.ludwig
  id = "trick/10063"
}

import {
  to = proxmox_virtual_environment_container.helferlein
  id = "trick/10064"
}

import {
  to = proxmox_virtual_environment_container.donald
  id = "trick/10066"
}

import {
  to = proxmox_virtual_environment_container.tammy
  id = "trick/10072"
}

import {
  to = proxmox_virtual_environment_container.daniel
  id = "trick/10073"
}

import {
  to = proxmox_virtual_environment_container.goofy
  id = "trick/10003"
}

import {
  to = proxmox_virtual_environment_container.alfons
  id = "trick/10067"
}

import {
  to = proxmox_virtual_environment_container.johann
  id = "trick/10070"
}

import {
  to = proxmox_virtual_environment_container.daisy
  id = "trick/10250"
}

import {
  to = proxmox_virtual_environment_container.ubuntu_cloudinit
  id = "NODE/50000"
}

import {
  to = proxmox_virtual_environment_container.dorette
  id = "tick/10020"
}

import {
  to = proxmox_virtual_environment_container.baptist
  id = "trick/10021"
}

import {
  to = proxmox_virtual_environment_container.klarabella
  id = "trick/10069"
}

import {
  to = proxmox_virtual_environment_container.gundel
  id = "trick/10033"
}

import {
  to = proxmox_virtual_environment_container.dussel
  id = "trick/10075"
}

import {
  to = proxmox_virtual_environment_container.franz
  id = "trick/10076"
}
