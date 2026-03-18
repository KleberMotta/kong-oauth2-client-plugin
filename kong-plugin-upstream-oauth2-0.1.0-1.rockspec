package = "kong-plugin-upstream-oauth2"
version = "0.1.0-1"

supported_platforms = { "linux", "macosx" }

source = {
  url = "git://github.com/olxbr/kong-oauth2-client-plugin",
  tag = "0.1.0",
}

description = {
  summary = "Kong plugin to obtain OAuth2 access tokens for upstream services",
  license = "Apache 2.0",
}

dependencies = {
  "lua ~> 5",
}

build = {
  type = "builtin",
  modules = {
    ["kong.plugins.upstream-oauth2.handler"] = "kong/plugins/upstream-oauth2/handler.lua",
    ["kong.plugins.upstream-oauth2.schema"] = "kong/plugins/upstream-oauth2/schema.lua",
    ["kong.plugins.upstream-oauth2.tokens"] = "kong/plugins/upstream-oauth2/tokens.lua",
  },
}
