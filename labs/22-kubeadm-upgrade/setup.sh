#!/usr/bin/env bash
# Cria o cluster cka-kubeadm numa versão abaixo, com o repositório apt do Kubernetes apontando para a versão
# ATUAL do cluster (como na prova: trocar o repositório para a versão nova faz parte da tarefa).
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() {
  kind delete cluster --name "$KUBEADM_CLUSTER" >/dev/null 2>&1 || true
  rm -f "$KUBEADM_KUBECONFIG"
}
limpar
[ "${1:-}" = limpar ] && exit 0
cria_cluster_kubeadm
export KUBECONFIG="$KUBEADM_KUBECONFIG"
kubectl wait --for=condition=Ready nodes --all --timeout=180s
menor="$(kubectl version -o json | sed -n 's/.*"minor": *"\([0-9]*\).*/\1/p' | tail -1)"
for n in "$KUBEADM_CLUSTER-control-plane" "$KUBEADM_CLUSTER-worker"; do
  docker exec "$n" sh -c "
    mkdir -p /etc/apt/keyrings
    curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.$menor/deb/Release.key -o /etc/apt/keyrings/kubernetes-apt-keyring.asc
    echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.asc] https://pkgs.k8s.io/core:/stable:/v1.$menor/deb/ /' > /etc/apt/sources.list.d/kubernetes.list
    apt-get update -qq"
done
kubectl create namespace loja
kubectl -n loja create deployment loja --image="$IMG_NGINX" --replicas=2
kubectl -n loja rollout status deploy/loja --timeout=180s
