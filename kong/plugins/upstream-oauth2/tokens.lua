local cjson = require "cjson.safe"
local http = require "resty.http"

local _M = {}

local function encode_basic_auth(client_id, client_secret)
  return "Basic " .. ngx.encode_base64(client_id .. ":" .. client_secret)
end

local function build_request(conf)
  local form = {
    grant_type = conf.grant_type,
  }

  if conf.scope and conf.scope ~= "" then
    form.scope = conf.scope
  end

  local headers = {
    ["Accept"] = "application/json",
    ["Content-Type"] = "application/x-www-form-urlencoded",
  }

  if conf.auth_method == "client_secret_basic" then
    headers["Authorization"] = encode_basic_auth(conf.client_id, conf.client_secret)
  else
    form.client_id = conf.client_id
    form.client_secret = conf.client_secret
  end

  return headers, ngx.encode_args(form)
end

local function format_error(status, raw_body, payload)
  local message

  if type(payload) == "table" then
    message = payload.error_description or payload.error or payload.message
  end

  if not message and raw_body and raw_body ~= "" then
    message = raw_body
  end

  return string.format("token endpoint returned status %s: %s", status, message or "unknown error")
end

function _M.get_cache_key(conf)
  return table.concat({
    "upstream-oauth2",
    conf.token_url,
    conf.client_id,
    conf.scope or "",
    conf.auth_method,
    conf.upstream_header_name,
  }, ":")
end

function _M.get_access_token(conf)
  local httpc = http.new()
  httpc:set_timeout(conf.timeout_ms)

  local headers, body = build_request(conf)
  local res, err = httpc:request_uri(conf.token_url, {
    method = "POST",
    body = body,
    headers = headers,
    ssl_verify = conf.ssl_verify,
  })

  if not res then
    return nil, "failed to request access token: " .. (err or "unknown error")
  end

  local payload, decode_err = cjson.decode(res.body)

  if res.status < 200 or res.status >= 300 then
    return nil, format_error(res.status, res.body, payload)
  end

  if not payload then
    return nil, "token endpoint returned invalid JSON: " .. (decode_err or "unknown error")
  end

  if type(payload.access_token) ~= "string" or payload.access_token == "" then
    return nil, "token endpoint response missing access_token"
  end

  local token = {
    access_token = payload.access_token,
    token_type = payload.token_type,
  }

  local expires_in = tonumber(payload.expires_in)
  if expires_in and expires_in > 0 then
    token.expires_in = expires_in
    token.expires_at = ngx.now() + expires_in
  end

  return token
end

function _M.is_expiring(token, leeway)
  if not token or not token.expires_at then
    return false
  end

  return token.expires_at <= (ngx.now() + leeway)
end

function _M.build_upstream_header(token, conf)
  local token_type = "Bearer"

  if conf.use_token_type and type(token.token_type) == "string" and token.token_type ~= "" then
    token_type = token.token_type
  end

  return token_type .. " " .. token.access_token
end

return _M
