#!/command/with-contenv sh
set -eu

HERMES_HOME="${HERMES_HOME:-/opt/data}"

as_hermes() {
    s6-setuidgid hermes /opt/hermes/bin/hermes "$@"
}

if ! as_hermes config get platforms.qqbot >/dev/null 2>&1; then
    echo "[init] writing default qqbot platform config"
    as_hermes config set platforms.qqbot.enabled true
    as_hermes config set platforms.qqbot.extra.dm_policy open
    as_hermes config set platforms.qqbot.extra.group_policy open
fi
