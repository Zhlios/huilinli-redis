#!/bin/sh
set -eu
config=/run/huilinli-redis/redis.conf
render-redis-config.sh "$config"
chown redis:redis "$config"
chmod 600 "$config"
# Delegate permissions and signal handling to the official Redis entrypoint.
exec /usr/local/bin/docker-entrypoint.sh redis-server "$config"
