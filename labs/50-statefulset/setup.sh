#!/usr/bin/env bash
# Só o namespace: o lab é montar o StatefulSet do zero.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns banco; rm -rf "$home/50"; }
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/50"
kubectl create namespace banco
