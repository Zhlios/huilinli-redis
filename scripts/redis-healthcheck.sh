#!/bin/sh
set -eu
export REDISCLI_AUTH="${REDIS_PASSWORD:?REDIS_PASSWORD is required}"
reply=$(redis-cli -h 127.0.0.1 -p "${PORT:-6379}" --no-auth-warning ping)
[ "$reply" = PONG ]
