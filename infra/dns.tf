data "cloudflare_zone" "jetbuilt" {
  name = "jetbuilt.com"
}

import {
  to = cloudflare_record.jetbot
  id = "e3d018b5a068ed95a81cb1902225b814/a2ceb03019db87893f490790b6401d82"
}

resource "cloudflare_record" "jetbot" {
  zone_id = data.cloudflare_zone.jetbuilt.id
  name    = "jetbot"
  type    = "A"
  content = aws_eip.flightdeck.public_ip
  proxied = true
}
