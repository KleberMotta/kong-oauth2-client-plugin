FROM public.ecr.aws/docker/library/kong:3.4

USER root
WORKDIR /opt/plugin

COPY kong-plugin-upstream-oauth2-0.1.0-1.rockspec /opt/plugin/
COPY kong /opt/plugin/kong

RUN luarocks install lua-resty-http \
 && luarocks make /opt/plugin/kong-plugin-upstream-oauth2-0.1.0-1.rockspec

USER kong
