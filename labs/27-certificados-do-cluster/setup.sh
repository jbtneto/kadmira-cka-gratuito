#!/usr/bin/env bash
# Nada quebrado: o lab é de leitura. Só prepara a pasta de respostas.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
command -v openssl >/dev/null 2>&1 || { echo "Este lab precisa do openssl instalado."; exit 1; }
limpar() { rm -rf "$home/27"; }
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/27"
