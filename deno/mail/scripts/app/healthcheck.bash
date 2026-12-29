#!/usr/bin/bash

set -e -o pipefail

check() {
  local service="$1"
  shift

  if ! "$@" >/dev/null 2>&1; then
    echo "Health check failed: $service" >&2
    return 1
  fi
}

check_pid() {
  local service="$1"
  local pidfile="$2"
  local pid

  if [[ ! -r "$pidfile" ]] || ! pid="$(cat "$pidfile")" || ! kill -0 "$pid" 2>/dev/null; then
    echo "Health check failed: $service" >&2
    return 1
  fi
}

# Use pid checks instead of spamc -K / postfix status to avoid logging
# "connection from" / "the Postfix mail system is running" every 30 seconds.
check_pid spamassassin /run/spamd/spamd.pid
check dovecot /usr/bin/doveadm service status
check_pid postfix /var/spool/postfix/pid/master.pid
check crupest-mail /usr/bin/curl --fail --silent --show-error --max-time 5 \
  http://127.0.0.1:2345/health
