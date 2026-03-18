# Kong OAuth2 Client Plugin

This repo contains a small Kong 3.4-compatible custom plugin that obtains an OAuth2 access token with the `client_credentials` grant and injects it into the upstream request.

I chose to rewrite it instead of porting the old community plugin line-by-line because the original `upstream-oauth2` implementation was built for Kong 2.x and depended on `BasePlugin`, which was removed in Kong 3.x.

## What it does

- Requests an access token from an OAuth2 token endpoint.
- Caches the token in Kong.
- Refreshes the token when it is close to expiration.
- Injects the token into the upstream request header.
- Invalidates the cached token when the upstream returns `401`.

## Supported flow

- `client_credentials`

## Config fields

- `token_url`: OAuth2 token endpoint.
- `client_id`: OAuth2 client id.
- `client_secret`: OAuth2 client secret.
- `scope`: optional scope string.
- `grant_type`: currently only `client_credentials`.
- `auth_method`: `client_secret_post` or `client_secret_basic`.
- `timeout_ms`: token endpoint timeout.
- `ssl_verify`: whether to verify TLS certificates.
- `cache_ttl`: Kong cache TTL used for the token record.
- `expiry_leeway`: seconds before expiry that force a refresh.
- `upstream_header_name`: header injected into the upstream request.
- `use_token_type`: if true, uses the `token_type` returned by the OAuth server.
- `keep_existing_authorization`: if true, preserves an incoming header instead of overriding it.
- `invalidate_token_on_upstream_401`: if true, clears the cached token after a `401` from the upstream.

## Why I rewrote it

The old community plugin was useful as a behavior reference, but this version is a clean Kong 3.4 implementation:

- no `BasePlugin`
- uses the current `handler.lua` table style
- uses `lua-resty-http`
- supports both `client_secret_post` and `client_secret_basic`
- keeps the same core behavior: fetch, cache, inject, invalidate on `401`

## Local test

This project includes a full local harness:

- Kong 3.4 with the plugin installed
- a mock OAuth2 token server
- a mock upstream that shows the received `Authorization` header

Run:

```bash
docker compose up --build -d
curl http://localhost:8000/demo/headers
curl http://localhost:3001/stats
```

Or run the verification script:

```bash
./scripts/verify.sh
```

The script validates:

- first request fetches `demo-token-1`
- second request reuses the cached token
- after expiry, Kong fetches `demo-token-2`
- after an upstream `401`, Kong invalidates the cache and fetches `demo-token-3`

## Files

- `kong/plugins/upstream-oauth2/`: plugin code
- `kong-plugin-upstream-oauth2-0.1.0-1.rockspec`: LuaRocks package definition
- `Dockerfile`: Kong image used for local testing
- `docker-compose.yml`: local stack
- `test/`: token server, upstream, and declarative Kong config
