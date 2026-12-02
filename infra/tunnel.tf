locals {
  tunnel_id      = "268ccfe4-7a36-4beb-89a7-df86e3a02aed"
  next_tunnel_id = "63782cc1-369b-4ed6-b7f2-e7b38ea15ffe"

  tunnel_ingress = {
    data  = "http://localhost:3000"
    id    = "http://localhost:9000"
    fleet = "http://localhost:8080"
  }

  hostname_tunnel = {
    data  = local.next_tunnel_id
    id    = local.next_tunnel_id
    fleet = local.next_tunnel_id
  }
}

import {
  to = cloudflare_zero_trust_tunnel_cloudflared_config.flightdeck
  id = "${data.cloudflare_zone.jetbuilt.account_id}/268ccfe4-7a36-4beb-89a7-df86e3a02aed"
}

resource "cloudflare_zero_trust_tunnel_cloudflared_config" "flightdeck" {
  account_id = data.cloudflare_zone.jetbuilt.account_id
  tunnel_id  = local.tunnel_id

  config {
    dynamic "ingress_rule" {
      for_each = local.tunnel_ingress
      content {
        hostname = "${ingress_rule.key}.jetbuilt.com"
        service  = ingress_rule.value
      }
    }
    ingress_rule {
      service = "http_status:404"
    }
  }
}

resource "cloudflare_zero_trust_tunnel_cloudflared_config" "flightdeck_next" {
  account_id = data.cloudflare_zone.jetbuilt.account_id
  tunnel_id  = local.next_tunnel_id

  config {
    dynamic "ingress_rule" {
      for_each = local.tunnel_ingress
      content {
        hostname = "${ingress_rule.key}.jetbuilt.com"
        service  = ingress_rule.value
      }
    }
    ingress_rule {
      service = "http_status:404"
    }
  }
}

import {
  to = cloudflare_record.tunnel["data"]
  id = "e3d018b5a068ed95a81cb1902225b814/453668bb64dba9bef8560aa73178c76d"
}

moved {
  from = cloudflare_record.id
  to   = cloudflare_record.tunnel["id"]
}

moved {
  from = cloudflare_record.fleet
  to   = cloudflare_record.tunnel["fleet"]
}

resource "cloudflare_record" "tunnel" {
  for_each = local.hostname_tunnel

  zone_id = data.cloudflare_zone.jetbuilt.id
  name    = each.key
  type    = "CNAME"
  content = "${each.value}.cfargotunnel.com"
  proxied = true
}
