local typedefs = require "kong.db.schema.typedefs"

return {
  name = "upstream-oauth2",
  fields = {
    {
      consumer = typedefs.no_consumer,
    },
    {
      protocols = typedefs.protocols_http,
    },
    {
      config = {
        type = "record",
        fields = {
          {
            token_url = {
              type = "string",
              required = true,
              len_min = 1,
            },
          },
          {
            client_id = {
              type = "string",
              required = true,
              len_min = 1,
            },
          },
          {
            client_secret = {
              type = "string",
              required = true,
              len_min = 1,
            },
          },
          {
            scope = {
              type = "string",
              required = false,
            },
          },
          {
            grant_type = {
              type = "string",
              default = "client_credentials",
              one_of = { "client_credentials" },
            },
          },
          {
            auth_method = {
              type = "string",
              default = "client_secret_post",
              one_of = { "client_secret_post", "client_secret_basic" },
            },
          },
          {
            timeout_ms = {
              type = "integer",
              default = 10000,
              between = { 1, 60000 },
            },
          },
          {
            ssl_verify = {
              type = "boolean",
              default = true,
            },
          },
          {
            cache_ttl = {
              type = "integer",
              default = 3600,
              between = { 1, 86400 },
            },
          },
          {
            expiry_leeway = {
              type = "integer",
              default = 5,
              between = { 0, 300 },
            },
          },
          {
            upstream_header_name = {
              type = "string",
              default = "Authorization",
              len_min = 1,
            },
          },
          {
            use_token_type = {
              type = "boolean",
              default = true,
            },
          },
          {
            keep_existing_authorization = {
              type = "boolean",
              default = false,
            },
          },
          {
            invalidate_token_on_upstream_401 = {
              type = "boolean",
              default = true,
            },
          },
        },
      },
    },
  },
}
