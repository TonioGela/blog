let
  zoneId = "fa7df376ac48095dd545081058321946"; # toniogela.dev
  zoneSetting = setting_id: value: {
    zone_id = zoneId;
    inherit setting_id value;
  };
in {
  terraform.required_providers.cloudflare.source = "cloudflare/cloudflare";
  provider.cloudflare = {}; # reads CLOUDFLARE_API_TOKEN from the environment

  resource.cloudflare_zone_setting = {
    always_use_https = zoneSetting "always_use_https" "on";
    # Off: no need for a cached copy of the site when the origin is down
    always_online = zoneSetting "always_online" "off";
    # Aggressive: also cacha static files with query strings (more cache hits)
    cache_level = zoneSetting "cache_level" "aggressive";
    # Send Early Hints (103) to preload CSS/JS faster
    early_hints = zoneSetting "early_hints" "on";
    # Rewrites http:// links inside the page to https://
    replace_insecure_js = zoneSetting "replace_insecure_js" "on";
    # Minimum TLS version accepted from clients: 1.3
    min_tls = zoneSetting "min_tls_version" "1.3";
    # Post-quantum key exchange (X25519MLKEM768) for TLS connections
    pq_keyex = zoneSetting "pq_keyex" "on";
    # Cloudflare → origin over HTTPS, without verifying the certificate (full)
    ssl = zoneSetting "ssl" "full";
    # HSTS: browsers use HTTPS only for one year, subdomains and preload included
    hsts = zoneSetting "security_header" {
      strict_transport_security = {
        enabled = true;
        max_age = 31536000;
        include_subdomains = true;
        preload = true;
        nosniff = true;
      };
    };
  };

  resource.cloudflare_ruleset = {
    # Rate limiting: blocca per 10s chi supera 100 richieste ogni 10s (per IP e colo)
    ratelimit = {
      zone_id = zoneId;
      name = "default";
      kind = "zone";
      phase = "http_ratelimit";
      rules = [{
        description = "Rate limiting per lucio";
        expression = ''(http.request.uri.path contains "")'';
        action = "block";
        enabled = true;
        ratelimit = {
          characteristics = [ "ip.src" "cf.colo.id" ];
          period = 10;
          requests_per_period = 100;
          mitigation_timeout = 10;
        };
      }];
    };

    # Redirect 301 da www.toniogela.dev a toniogela.dev (path e query preservati)
    www_redirect = {
      zone_id = zoneId;
      name = "default";
      kind = "zone";
      phase = "http_request_dynamic_redirect";
      rules = [{
        description = "Redirect to http w/o the www";
        expression = ''(http.host eq "www.toniogela.dev")'';
        action = "redirect";
        enabled = true;
        action_parameters = {
          from_value = {
            status_code = 301;
            preserve_query_string = true;
            target_url.expression = ''concat("https://toniogela.dev", http.request.uri.path)'';
          };
        };
      }];
    };
  };
}
