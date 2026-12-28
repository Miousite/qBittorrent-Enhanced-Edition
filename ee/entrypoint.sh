#!/bin/sh
set -eu
umask "${UMASK:-022}"
if [ "$(id -u):$(id -g)" != 1000:1000 ]; then
    echo 'qBee requires UID:GID 1000:1000.' >&2
    exit 1
fi
if [ "${1:-}" = --version ]; then exec qbittorrent-nox --version; fi
profile=/config/qBittorrent
conf=$profile/config/qBittorrent.conf
if [ ! -s "$conf" ] || [ ! -r "$conf" ] || [ ! -w "$conf" ]; then
    echo 'A separate, readable and writable qBee profile is required.' >&2
    exit 1
fi
for dir in /config "$profile" "$profile/config" "$profile/data" "$profile/logs" /Downloads /Downloads/temp; do
    if [ ! -d "$dir" ] || [ ! -x "$dir" ] || [ ! -w "$dir" ]; then
        printf 'Prepare an independent writable directory for 1000:1000: %s\n' "$dir" >&2
        exit 1
    fi
done
if [ "${1:-}" = --check-mounts ]; then
    echo 'qBee profile and directory access checks passed. No service started.'
    exit 0
fi
if [ "${QBT_LEGAL_NOTICE:-}" = confirm ]; then
    set -- --confirm-legal-notice "$@"
fi
if [ -n "${QBT_WEBUI_PORT:-}" ]; then
    set -- "--webui-port=$QBT_WEBUI_PORT" "$@"
fi
if [ -n "${QBT_TORRENTING_PORT:-}" ]; then
    set -- "--torrenting-port=$QBT_TORRENTING_PORT" "$@"
fi
exec qbittorrent-nox --profile=/config "$@"
