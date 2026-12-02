#!/usr/bin/env bash
# Namespace vazio. As permissões de cluster criadas pelo aluno são apagadas na limpeza.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() {
  limpa_ns monitor
  kubectl delete clusterrolebinding coletor-nos --ignore-not-found >/dev/null 2>&1 || true
  kubectl delete clusterrole leitor-de-nos --ignore-not-found >/dev/null 2>&1 || true
  rm -rf "$home/33"
}
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/33"
kubectl create namespace monitor
