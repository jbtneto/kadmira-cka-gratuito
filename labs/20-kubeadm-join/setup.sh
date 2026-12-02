#!/usr/bin/env bash
# Cria um cluster kubeadm à parte (cka-kubeadm) e tira o worker dele com kubeadm reset.
# O cluster principal do curso não é tocado.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() {
  kind delete cluster --name "$KUBEADM_CLUSTER" >/dev/null 2>&1 || true
  rm -rf "$home/20" "$KUBEADM_KUBECONFIG"
}
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/20"
cria_cluster_kubeadm
export KUBECONFIG="$KUBEADM_KUBECONFIG"
kubectl wait --for=condition=Ready nodes --all --timeout=180s
kubectl drain "$KUBEADM_CLUSTER-worker" --ignore-daemonsets --delete-emptydir-data --force
kubectl delete node "$KUBEADM_CLUSTER-worker"
docker exec "$KUBEADM_CLUSTER-worker" kubeadm reset -f
