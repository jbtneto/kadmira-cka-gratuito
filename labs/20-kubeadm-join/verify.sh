#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
export KUBECONFIG="$KUBEADM_KUBECONFIG"
w="$KUBEADM_CLUSTER-worker"

checa join "O nó $w precisa aparecer em kubectl get nodes com STATUS Ready." \
  igual "$(kubectl get node "$w" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}')" True

checa papel "O nó $w precisa do label node-role.kubernetes.io/worker." \
  sh -c "kubectl get node $w --show-labels | grep -q 'node-role.kubernetes.io/worker'"

checa certs "O arquivo ~/cka/20/certificados.txt precisa ter a saída de kubeadm certs check-expiration." \
  grep -q 'apiserver-kubelet-client' "$home/20/certificados.txt"

fim "Nó no cluster. O join é isto: um token, o hash da CA e o endereço da API."
