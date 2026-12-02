#!/usr/bin/env bash
# Deixa o cluster sem metrics-server, para ele ser instalado pelo Helm.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
command -v helm >/dev/null 2>&1 || { echo "Este lab precisa do helm instalado (veja ambiente/README.md)."; exit 1; }
limpar() {
  helm uninstall metrics-server -n kube-system >/dev/null 2>&1 || true
  kubectl delete -f "$(manifesto "metrics-server-${METRICS_SERVER_VERSAO}.yaml" "https://github.com/kubernetes-sigs/metrics-server/releases/download/${METRICS_SERVER_VERSAO}/components.yaml")" \
    --ignore-not-found >/dev/null 2>&1 || true
  helm repo remove metrics-server >/dev/null 2>&1 || true
  rm -rf "$home/37"
}
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/37"
