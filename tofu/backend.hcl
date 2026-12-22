# Gemeinsame Backend-Einstellungen für alle OpenTofu-Bereiche.
# Bucket in Cloudflare R2. Endpoint und Zugangsdaten kommen aus
# secrets/tofu.sops.env (AWS_ENDPOINT_URL_S3, AWS_ACCESS_KEY_ID, AWS_SECRET_ACCESS_KEY).
bucket                      = "homelab-tfstate"
region                      = "auto"
use_path_style              = true
use_lockfile                = true
skip_credentials_validation = true
skip_region_validation      = true
skip_requesting_account_id  = true
skip_metadata_api_check     = true
skip_s3_checksum            = true
