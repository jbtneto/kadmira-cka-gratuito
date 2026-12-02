#!/usr/bin/env bash
# Gera a chave e o pedido de certificado da usuária bia (o que ela mandaria para o administrador).
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
command -v openssl >/dev/null 2>&1 || { echo "Este lab precisa do openssl instalado."; exit 1; }
limpar() {
  kubectl delete csr bia --ignore-not-found >/dev/null 2>&1 || true
  limpa_ns projetos
  rm -rf "$home/28"
}
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/28"
openssl genrsa -out "$home/28/bia.key" 2048 2>/dev/null
openssl req -new -key "$home/28/bia.key" -subj "/CN=bia/O=devs" -out "$home/28/bia.csr"
kubectl create namespace projetos
kubectl -n projetos create deployment vitrine --image="$IMG_NGINX" --replicas=1
kubectl -n projetos rollout status deploy/vitrine --timeout=120s
