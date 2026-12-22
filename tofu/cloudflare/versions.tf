terraform {
  required_version = ">= 1.10"

  backend "s3" {
    key = "cloudflare/terraform.tfstate"
  }

  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.0"
    }
  }
}

# Token aus der Umgebung: CLOUDFLARE_API_TOKEN (Rechte: Zone.DNS Edit für webdesjan.de)
provider "cloudflare" {}

variable "zone_name" {
  type    = string
  default = "webdesjan.de"
}

data "cloudflare_zone" "main" {
  filter = {
    name = var.zone_name
  }
}
