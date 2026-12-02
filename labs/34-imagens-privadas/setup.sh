#!/usr/bin/env bash
# Deployment apontando para um registro que não existe: o lab confere a configuração, não o download.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns privado; }
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace privado
kubectl -n privado create serviceaccount construtor
kubectl -n privado create deployment app --image=registro.exemplo.local/time/app:1.0
