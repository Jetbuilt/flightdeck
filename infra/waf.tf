import {
  to = cloudflare_ruleset.waf_managed
  id = "zone/e3d018b5a068ed95a81cb1902225b814/eacf4a9b0c404abcb08821addeb871a8"
}

resource "cloudflare_ruleset" "waf_managed" {
  zone_id = data.cloudflare_zone.jetbuilt.id
  name    = "default"
  kind    = "zone"
  phase   = "http_request_firewall_managed"

  rules {
    action = "skip"
    action_parameters {
      ruleset = "current"
    }
    expression  = "http.host eq \"app.jetbuilt.com\" and http.request.method eq \"POST\" and http.request.uri.path in {\"/stripewebhook\" \"/nylas/webhook\" \"/rails/action_mailbox/postmark/inbound_emails\"}"
    description = "App: signature-verified webhooks skip the managed rules"
    enabled     = true
    logging {
      enabled = true
    }
  }

  rules {
    action = "skip"
    action_parameters {
      rules = {
        "efb7b8c949ac4650a09736fc376e9aee" = "fb0268d1a3c24d8e9efa8c82609562ce"
      }
    }
    expression  = "http.host eq \"app.jetbuilt.com\" and http.request.uri.path eq \"/api/users\""
    description = "App: API integrations send X-Original-Url, which Rails ignores; skip that header anomaly rule on /api/users"
    enabled     = true
    logging {
      enabled = true
    }
  }

  rules {
    action = "execute"
    action_parameters {
      id = "efb7b8c949ac4650a09736fc376e9aee"
      overrides {
        action = "log"
      }
    }
    expression  = "true"
    description = "Cloudflare Managed Ruleset on every proxied jetbuilt.com host"
    enabled     = true
  }
}
