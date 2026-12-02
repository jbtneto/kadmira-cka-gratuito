#!/usr/bin/env bash
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
# Um Deployment cujo comando tem erro de digitação.
limpar() { limpa_ns config; }
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace config
kubectl -n config create deployment relogio --image="$IMG_BUSYBOX" -- sleeep 360000
