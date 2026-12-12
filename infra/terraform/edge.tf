data "cloudflare_zone" "app" {
  zone_id = var.cloudflare_zone_id
  lifecycle {
    postcondition {
      condition     = self.account.id == var.cloudflare_account_id && self.status == "active" && !self.paused
      error_message = "The tunnel account must own an active, unpaused zone."
    }
  }
}

resource "cloudflare_zero_trust_tunnel_cloudflared" "app" {
  account_id = var.cloudflare_account_id
  name       = "${var.project_name}-${var.environment}"
  config_src = "cloudflare"
}

resource "cloudflare_zero_trust_tunnel_cloudflared_config" "app" {
  account_id = var.cloudflare_account_id
  tunnel_id  = cloudflare_zero_trust_tunnel_cloudflared.app.id
  config = {
    ingress = [
      { hostname = var.hostname, service = "http://127.0.0.1:8080" },
      { service = "http_status:404" },
    ]
  }
}

resource "cloudflare_dns_record" "app" {
  zone_id = var.cloudflare_zone_id
  name    = var.hostname
  content = "${cloudflare_zero_trust_tunnel_cloudflared.app.id}.cfargotunnel.com"
  type    = "CNAME"
  ttl     = 1
  proxied = true

  lifecycle {
    precondition {
      condition = var.hostname == data.cloudflare_zone.app.name || (
        endswith(var.hostname, ".${data.cloudflare_zone.app.name}") &&
        length(split(".", var.hostname)) == length(split(".", data.cloudflare_zone.app.name)) + 1
      )
      error_message = "hostname must be the configured zone apex or one level below it for Universal SSL."
    }
  }
}

resource "cloudflare_bot_management" "app" {
  zone_id    = var.cloudflare_zone_id
  fight_mode = var.bot_fight_mode
}

locals {
  app_host   = "http.host eq ${jsonencode(var.hostname)}"
  cache_read = "http.request.method in {\"GET\" \"HEAD\"}"
  cache_api = join(" and ", [
    format("(%s)", join(" or ", [
      "(http.request.uri.path in {\"/api/teams\" \"/api/status\" \"/api/standings\" \"/api/popularity\"} and http.request.uri.query eq \"\")",
      "(http.request.uri.path eq \"/api/schedule\" and http.request.uri.query eq \"limit=100\")",
      "(http.request.uri.path eq \"/api/transactions\" and http.request.uri.query eq \"limit=10\")",
      "(http.request.uri.path eq \"/api/leaders\" and http.request.uri.query in {\"limit=5&stat=PTS\" \"limit=5&stat=REB\" \"limit=5&stat=AST\"})",
    ])),
    "not http.request.headers.truncated",
    "not has_key(http.request.headers, \"authorization\")",
    "not has_key(http.request.headers, \"cookie\")",
  ])
}

resource "cloudflare_ruleset" "cache" {
  zone_id = var.cloudflare_zone_id
  name    = "NBA origin cache policy"
  kind    = "zone"
  phase   = "http_request_cache_settings"
  rules = [
    {
      ref         = "nba_default_bypass"
      description = "Bypass cache outside the public allowlist"
      expression  = "(${local.app_host})"
      action      = "set_cache_settings"
      action_parameters = {
        cache       = false
        browser_ttl = { mode = "respect_origin" }
      }
    },
    {
      ref         = "nba_public_reads"
      description = "Honor app TTL on anonymous public reads"
      expression  = "(${local.app_host} and ${local.cache_read} and ${local.cache_api})"
      action      = "set_cache_settings"
      action_parameters = {
        cache       = true
        edge_ttl    = { mode = "bypass_by_default" }
        browser_ttl = { mode = "respect_origin" }
      }
    },
    {
      ref         = "nba_vite_assets"
      description = "Reuse fingerprinted Vite assets across query variants"
      expression  = "(${local.app_host} and ${local.cache_read} and starts_with(http.request.uri.path, \"/assets/\"))"
      action      = "set_cache_settings"
      action_parameters = {
        cache       = true
        edge_ttl    = { mode = "bypass_by_default" }
        browser_ttl = { mode = "respect_origin" }
        cache_key = {
          cache_deception_armor = true
          custom_key            = { query_string = { exclude = { all = true } } }
        }
      }
    },
  ]
}

resource "cloudflare_ruleset" "rate_limit" {
  zone_id = var.cloudflare_zone_id
  name    = "NBA request limit"
  kind    = "zone"
  phase   = "http_ratelimit"
  rules = [{
    ref         = "nba_rate_limit"
    description = "Limit League Office API requests by source IP"
    expression  = "(http.request.uri.path wildcard \"/api/admin/*\")"
    action      = "block"
    ratelimit = {
      characteristics     = ["cf.colo.id", "ip.src"]
      period              = 10
      requests_per_period = 300
      mitigation_timeout  = 10
    }
  }]
}

resource "cloudflare_ruleset" "redirect" {
  zone_id = var.cloudflare_zone_id
  name    = "NBA HTTPS redirect"
  kind    = "zone"
  phase   = "http_request_dynamic_redirect"
  rules = [{
    ref         = "nba_https"
    description = "Redirect this hostname to HTTPS"
    expression  = "(${local.app_host} and not ssl)"
    action      = "redirect"
    action_parameters = {
      from_value = {
        status_code           = 308
        preserve_query_string = true
        target_url            = { expression = "concat(\"https://\", http.host, http.request.uri.path)" }
      }
    }
  }]
}
