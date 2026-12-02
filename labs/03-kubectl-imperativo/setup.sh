#!/usr/bin/env bash
# Só prepara o namespace e a pasta de trabalho: o lab é criar tudo do zero, rápido.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns treino; rm -rf "$home/03"; }
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace treino
mkdir -p "$home/03"
