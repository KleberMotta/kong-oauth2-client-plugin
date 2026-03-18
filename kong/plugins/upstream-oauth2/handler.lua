local tokens = require "kong.plugins.upstream-oauth2.tokens"

local UpstreamOAuth2Handler = {
  VERSION = "0.1.0",
  PRIORITY = 760,
}

local function purge_cache_key(cache_key)
  local ok, err = kong.cache:invalidate(cache_key)
  if not ok then
    kong.log.warn("failed to invalidate upstream access token cache: ", err)
  end

  kong.cache:invalidate_local(cache_key)
end

local function load_access_token(conf)
  local cache_key = tokens.get_cache_key(conf)
  local token
  local err

  for _ = 1, 2 do
    token, err = kong.cache:get(cache_key, { ttl = conf.cache_ttl }, tokens.get_access_token, conf)

    if err then
      return nil, err, cache_key
    end

    if token and token.access_token and not tokens.is_expiring(token, conf.expiry_leeway) then
      return token, nil, cache_key
    end

    purge_cache_key(cache_key)
  end

  return nil, "access token missing or expired", cache_key
end

function UpstreamOAuth2Handler:access(conf)
  if conf.keep_existing_authorization then
    local existing = kong.request.get_header(conf.upstream_header_name)
    if existing and existing ~= "" then
      return
    end
  end

  local token, err, cache_key = load_access_token(conf)
  if not token then
    kong.log.err("failed to obtain upstream access token: ", err)
    return kong.response.exit(502, {
      message = "failed to obtain upstream access token",
      reason = err,
    })
  end

  kong.ctx.plugin.cache_key = cache_key
  kong.service.request.set_header(conf.upstream_header_name, tokens.build_upstream_header(token, conf))
end

function UpstreamOAuth2Handler:header_filter(conf)
  if not conf.invalidate_token_on_upstream_401 then
    return
  end

  if kong.response.get_status() ~= 401 then
    return
  end

  local cache_key = kong.ctx.plugin.cache_key or tokens.get_cache_key(conf)
  purge_cache_key(cache_key)
end

return UpstreamOAuth2Handler
