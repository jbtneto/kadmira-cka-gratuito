#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
export KUBECONFIG="$KUBEADM_KUBECONFIG"
cp="$KUBEADM_CLUSTER-control-plane"
w="$KUBEADM_CLUSTER-worker"
kubelet() { kubectl get node "$1" -o jsonpath='{.status.nodeInfo.kubeletVersion}'; }
pronto() {
  igual "$(kubectl get node "$1" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}')" True &&
    [ "$(kubectl get node "$1" -o jsonpath='{.spec.unschedulable}')" != true ]
}

cplane() {
  kubectl version -o json | grep -A8 serverVersion | grep -q "\"gitVersion\": \"$KUBEADM_VERSAO_ALVO\." &&
    kubelet "$cp" | grep -q "^$KUBEADM_VERSAO_ALVO\."
}
checa control-plane "A API e o kubelet do nó $cp precisam estar na $KUBEADM_VERSAO_ALVO." cplane

checa worker "O kubelet do nó $w precisa estar na $KUBEADM_VERSAO_ALVO." sh -c "kubectl get node $w -o jsonpath='{.status.nodeInfo.kubeletVersion}' | grep -q '^$KUBEADM_VERSAO_ALVO\.'"

saudavel() { pronto "$cp" && pronto "$w" && igual "$(jp loja deploy/loja '{.status.readyReplicas}')" 2; }
checa saudavel "Os dois nós precisam estar Ready e sem cordon, e o Deployment loja com 2 réplicas prontas." saudavel

fim "Cluster atualizado, uma versão por vez, sem derrubar a aplicação."
