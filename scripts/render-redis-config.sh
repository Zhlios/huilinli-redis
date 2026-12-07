#!/bin/sh
set -eu

fail() { printf '%s\n' "$1" >&2; exit 1; }
password=${REDIS_PASSWORD:-}
# Restrict to hex so passwords cannot inject Redis configuration directives.
# Generate using: openssl rand -hex 32
case "$password" in ''|*[!a-fA-F0-9]*) fail 'REDIS_PASSWORD must be 32-128 hexadecimal characters' ;; esac
[ "${#password}" -ge 32 ] && [ "${#password}" -le 128 ] || fail 'REDIS_PASSWORD must be 32-128 hexadecimal characters'
port=${PORT:-6379}
case "$port" in ''|*[!0-9]*) fail 'PORT must be an integer' ;; esac
[ "${#port}" -le 5 ] && [ "$port" -ge 1024 ] && [ "$port" -le 65535 ] || fail 'PORT must be between 1024 and 65535'
memory=${REDIS_MAXMEMORY:-128mb}
case "$memory" in *mb) amount=${memory%mb} ;; *) fail 'REDIS_MAXMEMORY must use whole megabytes, for example 128mb' ;; esac
case "$amount" in ''|*[!0-9]*) fail 'Invalid REDIS_MAXMEMORY' ;; esac
[ "${#amount}" -le 6 ] && [ "$amount" -ge 16 ] || fail 'REDIS_MAXMEMORY must be at least 16mb'
[ "$#" -eq 1 ] || fail 'Expected configuration output path'

umask 077
cat > "$1" <<EOF
bind 0.0.0.0
port $port
protected-mode yes
requirepass $password
daemonize no
logfile ""
dir /data
appendonly yes
appendfsync everysec
save ""
maxmemory $memory
maxmemory-policy noeviction
timeout 0
tcp-keepalive 60
EOF
