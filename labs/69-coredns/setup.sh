#!/usr/bin/env bash
# Troca a zona do plugin kubernetes no Corefile: nomes de Service deixam de resolver.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ORIG="$HOME/.kube/cka-coredns-original.yaml"
limpar() {
  if [ -f "$ORIG" ]; then
    kubectl -n kube-system get cm coredns -o jsonpath='{.data.Corefile}' > "$home/.Corefile.atual" 2>/dev/null || true
    kubectl -n kube-system create configmap coredns --from-file=Corefile="$ORIG" --dry-run=client -o yaml | kubectl apply -f - >/dev/null
    kubectl -n kube-system scale deploy coredns --replicas="$(cat "$ORIG.replicas")" >/dev/null
    kubectl -n kube-system rollout restart deploy coredns >/dev/null
    kubectl -n kube-system rollout status deploy coredns --timeout=180s >/dev/null
    rm -f "$ORIG" "$ORIG.replicas" "$home/.Corefile.atual"
  fi
  limpa_ns nomes
  rm -rf "$home/69"
}
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/69"
kubectl -n kube-system get cm coredns -o jsonpath='{.data.Corefile}' > "$ORIG"
kubectl -n kube-system get deploy coredns -o jsonpath='{.spec.replicas}' > "$ORIG.replicas"
kubectl create namespace nomes
cria_app_eco nomes painel 1
sed 's/kubernetes cluster\.local/kubernetes cluster.interno/' "$ORIG" > "$home/69/.Corefile.quebrado"
kubectl -n kube-system create configmap coredns --from-file=Corefile="$home/69/.Corefile.quebrado" --dry-run=client -o yaml | kubectl apply -f -
rm -f "$home/69/.Corefile.quebrado"
kubectl -n kube-system rollout restart deploy coredns
kubectl -n kube-system rollout status deploy coredns --timeout=180s
