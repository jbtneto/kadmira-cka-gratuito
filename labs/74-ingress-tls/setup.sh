#!/usr/bin/env bash
# Entrega o certificado e a chave em arquivo, e a aplicação já rodando. Garante o controlador (Traefik).
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
command -v openssl >/dev/null 2>&1 || { echo "Este lab precisa do openssl instalado."; exit 1; }
limpar() { limpa_ns seguro; rm -rf "$home/74"; }
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/74"
garante_traefik
gera_certificado "$home/74" loja.seguro.local
kubectl create namespace seguro
cria_app_eco seguro loja 2
