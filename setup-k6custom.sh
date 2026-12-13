#!/usr/bin/env bash
set -euo pipefail

usage() {
    echo "Usage: ${0##*/} [--smoke]"
}

smoke=false
if (( $# > 1 )); then
    usage >&2
    exit 2
fi
case "${1:-}" in
    "") ;;
    --smoke) smoke=true ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; exit 2 ;;
esac

cd "$(dirname "${BASH_SOURCE[0]}")/docker"
if ! docker info >/dev/null; then
    echo "Start Docker before running setup." >&2
    exit 1
fi

if [[ ! -e .env && -z "${K6_INFLUXDB_TOKEN:-}" ]]; then
    token=$(openssl rand -hex 32)
    (umask 077; set -o noclobber; printf 'K6_INFLUXDB_TOKEN=%s\n' "$token" > .env)
fi

if ! docker compose up -d --build --wait --wait-timeout 60; then
    echo "Setup failed. For an existing InfluxDB volume, set its original token in docker/.env." >&2
    exit 1
fi

if ! "$smoke" && [[ -t 0 ]]; then
    read -r -p "Run the showcase API and UI tests now? [Y/n] " answer || answer=n
    [[ "$answer" =~ ^([Yy]([Ee][Ss])?)?$ ]] && smoke=true
fi

failed=false
if "$smoke"; then
    tags=(--tag project=quickPizza --tag release=setup --tag buildId=00000000)
    docker compose exec -T k6 k6 run /tests/API/apiSample.js \
        --tag testName=K6-API-apiSample --tag testType=K6-API "${tags[@]}" || failed=true
    docker compose exec -T k6 k6 run /tests/UI/uiSample.ts \
        --tag testName=K6-UI-quickPizzaSample --tag testType=K6-UI "${tags[@]}" || failed=true
fi

title="Setup complete."
if [[ -t 1 && "${TERM:-dumb}" != dumb && -z "${NO_COLOR:-}" ]]; then
    title=$'\033[1;32m'"$title"$'\033[0m'
fi

line='========================================================'
printf '\n%s\n  %s\n\n' "$line" "$title"
printf '  Grafana dashboards: http://localhost:3000/dashboards\n'
printf '  Grafana login:      admin / admin\n\n'
printf '  InfluxDB UI:        http://localhost:8086\n'
printf '  InfluxDB login:     k6user / k6password\n'
printf '%s\n\n' "$line"

if "$failed"; then
    echo "Showcase tests failed. Check the k6 output above." >&2
    exit 1
fi
