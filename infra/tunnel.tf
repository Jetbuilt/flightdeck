locals {
  tunnel_id = "268ccfe4-7a36-4beb-89a7-df86e3a02aed"
}

import {
  to = cloudflare_zero_trust_tunnel_cloudflared_config.flightdeck
  id = "${data.cloudflare_zone.jetbuilt.account_id}/268ccfe4-7a36-4beb-89a7-df86e3a02aed"
}

resource "cloudflare_zero_trust_tunnel_cloudflared_config" "flightdeck" {
  account_id = data.cloudflare_zone.jetbuilt.account_id
  tunnel_id  = local.tunnel_id

  config {
    ingress_rule {
      hostname = "data.jetbuilt.com"
      service  = "http://localhost:3000"
    }
    ingress_rule {
      hostname = "id.jetbuilt.com"
      service  = "http://localhost:9000"
    }
    ingress_rule {
      hostname = "fleet.jetbuilt.com"
      service  = "http://localhost:8080"
    }
    ingress_rule {
      service = "http_status:404"
    }
  }
}

resource "cloudflare_record" "id" {
  zone_id = data.cloudflare_zone.jetbuilt.id
  name    = "id"
  type    = "CNAME"
  content = "${local.tunnel_id}.cfargotunnel.com"
  proxied = true
}

resource "cloudflare_record" "fleet" {
  zone_id = data.cloudflare_zone.jetbuilt.id
  name    = "fleet"
  type    = "CNAME"
  content = "${local.tunnel_id}.cfargotunnel.com"
  proxied = true
}
