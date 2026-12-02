locals {
  fleet_host         = "fleet.jetbuilt.com"
  fleet_api_versions = ["v1", "latest"]

  fleet_public_paths = concat(
    [
      "api/osquery/*",
      "api/v1/osquery/*",
      "api/fleet/orbit/*",
      "api/fleet/device/ping",
      "device/*",
      "assets/*",
      "enroll",
      "mdm/apple/scep",
      "mdm/apple/mdm",
      "mdm/sso",
      "mdm/sso/callback",
      "api/mdm/apple/enroll",
      "api/mdm/acme/*",
      "api/mdm/microsoft/*",
    ],
    flatten([for v in local.fleet_api_versions : [
      "api/${v}/fleet/device/*",
      "api/${v}/fleet/sso/callback",
      "api/${v}/fleet/mdm/sso",
      "api/${v}/fleet/mdm/sso/callback",
      "api/${v}/fleet/mdm/setup/eula/*",
      "api/${v}/fleet/mdm/bootstrap",
      "api/${v}/fleet/enrollment_profiles/ota",
      "api/${v}/fleet/ota_enrollment",
    ]]),
  )
}

resource "cloudflare_zero_trust_access_policy" "fleet_staff" {
  account_id = local.cloudflare_account_id
  name       = "Fleet staff"
  decision   = "allow"

  include {
    github {
      identity_provider_id = local.cloudflare_github_idp_id
      name                 = "Jetbuilt"
      teams                = ["Staff"]
    }
  }
}

resource "cloudflare_zero_trust_access_policy" "fleet_devices" {
  account_id = local.cloudflare_account_id
  name       = "Fleet device endpoints"
  decision   = "bypass"

  include {
    everyone = true
  }
}

resource "cloudflare_zero_trust_access_application" "fleet" {
  account_id                = local.cloudflare_account_id
  name                      = "Fleet"
  domain                    = local.fleet_host
  type                      = "self_hosted"
  session_duration          = "24h"
  allowed_idps              = [local.cloudflare_github_idp_id]
  auto_redirect_to_identity = true
  policies                  = [cloudflare_zero_trust_access_policy.fleet_staff.id]
}

resource "cloudflare_zero_trust_access_application" "fleet_devices" {
  account_id = local.cloudflare_account_id
  name       = "Fleet device endpoints"
  domain     = "${local.fleet_host}/${local.fleet_public_paths[0]}"
  type       = "self_hosted"
  policies   = [cloudflare_zero_trust_access_policy.fleet_devices.id]

  dynamic "destinations" {
    for_each = local.fleet_public_paths
    content {
      uri = "${local.fleet_host}/${destinations.value}"
    }
  }
}
