#!/usr/bin/env bash
# Instala o cert-manager (um operador de verdade, com CRDs) e deixa o namespace do site pronto.
# Precisa de internet na primeira vez. A limpeza apaga os recursos do lab e mantém o operador instalado.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() {
  limpa_ns site
  kubectl delete clusterissuer interno --ignore-not-found >/dev/null 2>&1 || true
  rm -rf "$home/43"
}
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/43"
if ! kubectl -n cert-manager get deploy cert-manager-webhook >/dev/null 2>&1; then
  kubectl apply -f "$(manifesto "cert-manager-${CERT_MANAGER_VERSAO}.yaml" "https://github.com/cert-manager/cert-manager/releases/download/${CERT_MANAGER_VERSAO}/cert-manager.yaml")"
fi
for d in cert-manager cert-manager-cainjector cert-manager-webhook; do
  kubectl -n cert-manager rollout status "deploy/$d" --timeout=300s
done
kubectl create namespace site
# O webhook leva alguns segundos para aceitar chamadas depois de ficar Ready.
espera 90 kubectl apply --dry-run=server -f - <<'YAML'
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata: { name: teste-de-prontidao }
spec: { selfSigned: {} }
YAML
