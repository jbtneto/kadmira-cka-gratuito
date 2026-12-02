#!/usr/bin/env bash
# Duas versões da loja e um Gateway só com HTTP. As rotas são do aluno.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
command -v openssl >/dev/null 2>&1 || { echo "Este lab precisa do openssl instalado."; exit 1; }
limpar() { limpa_ns rotas; rm -rf "$home/76"; }
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/76"
garante_traefik
gera_certificado "$home/76" seguro.exemplo.local
kubectl create namespace rotas
cria_app_eco rotas loja-v1 1
cria_app_eco rotas loja-v2 1
cat <<'YAML' | kubectl -n rotas apply -f -
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata: { name: rotas-gw }
spec:
  gatewayClassName: traefik
  listeners:
    - { name: http, protocol: HTTP, port: 80 }
YAML
kubectl -n rotas wait --for=condition=Programmed gateway/rotas-gw --timeout=120s
