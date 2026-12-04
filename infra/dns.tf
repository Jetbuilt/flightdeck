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

resource "cloudflare_record" "stripe_verification" {
  zone_id = data.cloudflare_zone.jetbuilt.id
  name    = "jetbuilt.com"
  type    = "TXT"
  content = "stripe-verification=88748C33C55A581E64F45653D327AA4DA1D82AD1DC455158E7D15B058652A886"
}
