#!/usr/bin/env bash
# Namespace vazio.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns restrito; }
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace restrito
