#!/usr/bin/env bash
# catalogo sem Service nenhum; busca com um Service cujo targetPort não é a porta do container.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns rede; rm -rf "$home/67"; }
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/67"
kubectl create namespace rede
cria_app_eco rede catalogo 2
kubectl -n rede delete svc catalogo
cria_app_eco rede busca 2
kubectl -n rede patch svc busca --type=json -p='[{"op":"replace","path":"/spec/ports/0/targetPort","value":8080}]'
