# Caddy DNS challenge

Caddy gets its TLS certificates from Let's Encrypt through the Cloudflare DNS challenge.

## How the DNS challenge works

1. Caddy asks Let's Encrypt for a certificate.
2. Let's Encrypt asks for a TXT record at `_acme-challenge.<domain>`.
3. Caddy creates the record through the Cloudflare API.
4. Caddy waits until it can see the record through DNS itself.
5. Caddy tells Let's Encrypt to check, and it issues the certificate.

## The problem

Step 4 never succeeded, so no certificate was issued.
Caddy logged `timed out waiting for record to fully propagate`, and every TLS handshake failed with an internal error.

The LAN router intercepts every DNS query on port 53, whatever server it is sent to, and answers it from its own cache.
It caches the "record not found" answer for up to 30 minutes, longer than Caddy waits.
Querying `1.1.1.1` or Cloudflare's own nameservers does not help, since the router answers those too.

To spot it, `dig` an authoritative nameserver directly:

```sh
dig TXT _acme-challenge.alvidir.com @dee.ns.cloudflare.com
```

A real answer has the `aa` flag.
If `aa` is missing and the TTL counts down like the router's, the query was intercepted.

## The fix

Skip Caddy's own check, since Let's Encrypt verifies the record from outside the LAN:

```caddyfile
tls {
  dns cloudflare {env.CLOUDFLARE_API_TOKEN}
  propagation_timeout -1
  propagation_delay 30s
}
```

`propagation_timeout -1` disables the check.
`propagation_delay` gives Cloudflare time to publish the record first.

## Regular setup

On a network that does not intercept DNS, a single global option is enough:

```caddyfile
{
  acme_dns cloudflare {env.CLOUDFLARE_API_TOKEN}
}
```

If the local resolver is only slow or stale, point Caddy to public resolvers instead of disabling the check:

```caddyfile
{
  tls_resolvers 1.1.1.1 1.0.0.1
}
```
