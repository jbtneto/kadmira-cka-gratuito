#!/usr/bin/env bash
# Dois defeitos no DNS do cluster: CoreDNS com zero réplicas e o Service kube-dns com o seletor trocado.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() {
  kubectl -n kube-system patch svc kube-dns --type=merge -p '{"spec":{"selector":{"k8s-app":"kube-dns"}}}' >/dev/null 2>&1 || true
  kubectl -n kube-system scale deploy coredns --replicas=2 >/dev/null 2>&1 || true
  kubectl -n kube-system rollout status deploy/coredns --timeout=180s >/dev/null 2>&1 || true
  limpa_ns diagnostico
}
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace diagnostico
cria_app_eco diagnostico web 1
kubectl -n diagnostico run cliente --image="$IMG_BUSYBOX" --command -- sleep 360000
kubectl -n diagnostico wait --for=condition=Ready pod/cliente --timeout=120s
kubectl -n kube-system scale deploy coredns --replicas=0
kubectl -n kube-system patch svc kube-dns --type=merge -p '{"spec":{"selector":{"k8s-app":"dns-antigo"}}}'
espera 90 sh -c "[ -z \"\$(kubectl -n kube-system get pods -l k8s-app=kube-dns --no-headers 2>/dev/null)\" ]"
