#!/usr/bin/env bash
# Só registra qual é a classe padrão atual (para devolver na limpeza) e cria o namespace.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ORIG="$HOME/.kube/cka-sc-padrao"
padrao_atual() {
  kubectl get sc -o jsonpath='{range .items[?(@.metadata.annotations.storageclass\.kubernetes\.io/is-default-class=="true")]}{.metadata.name}{"\n"}{end}' | grep -v '^rapido$' | head -1
}
limpar() {
  limpa_ns cofre
  for pv in $(kubectl get pv -o jsonpath='{range .items[?(@.spec.storageClassName=="rapido")]}{.metadata.name}{"\n"}{end}'); do
    kubectl delete pv "$pv" --wait=false >/dev/null 2>&1 || true
  done
  kubectl delete sc rapido --ignore-not-found >/dev/null
  if [ -s "$ORIG" ]; then
    kubectl annotate sc "$(cat "$ORIG")" storageclass.kubernetes.io/is-default-class=true --overwrite >/dev/null
    rm -f "$ORIG"
  fi
  rm -rf "$home/79"
}
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/79"
padrao_atual > "$ORIG"
[ -s "$ORIG" ] || { echo "O cluster não tem StorageClass padrão; este lab precisa de uma."; exit 1; }
kubectl create namespace cofre
