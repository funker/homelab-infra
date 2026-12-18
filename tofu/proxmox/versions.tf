terraform {
  required_version = ">= 1.10"

  backend "s3" {
    key = "proxmox/terraform.tfstate"
  }

  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.102"
    }
  }
}

# Endpoint und Token aus der Umgebung:
#   PROXMOX_VE_ENDPOINT=https://10.1.1.6:8006/
#   PROXMOX_VE_API_TOKEN=api@pam!opentofu=<secret>
provider "proxmox" {
  insecure = true # selbstsigniertes PVE-Zertifikat

  ssh {
    agent    = true
    username = "root"
    node {
      name    = "tick"
      address = "10.1.1.6"
    }
    node {
      name    = "trick"
      address = "10.1.1.7"
    }
  }
}
