#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
r=metrics-server

checa repo "O repositório metrics-server precisa aparecer em helm repo list." \
  sh -c "helm repo list 2>/dev/null | grep -q 'kubernetes-sigs.github.io/metrics-server'"

release() {
  helm status $r -n kube-system | grep -q 'STATUS: deployed' &&
    helm get values $r -n kube-system | grep -q -- '--kubelet-insecure-tls' && espera 20 kubectl top nodes
}
checa release "A release metrics-server precisa estar deployed em kube-system, com o argumento --kubelet-insecure-tls, e kubectl top nodes precisa funcionar." release

upgrade() {
  [ "$(helm history $r -n kube-system --max 20 | grep -c -E '^[0-9]+')" -ge 2 ] &&
    igual "$(jp kube-system deploy/metrics-server '{.spec.replicas}')" 2 &&
    igual "$(jp kube-system deploy/metrics-server '{.status.readyReplicas}')" 2 &&
    helm get values $r -n kube-system | grep -q -- '--kubelet-insecure-tls'
}
checa upgrade "A release precisa ter pelo menos 2 revisões, 2 réplicas prontas e manter o argumento --kubelet-insecure-tls." upgrade

checa valores "O arquivo ~/cka/37/valores.yaml precisa ter os valores da release (com replicas e args)." \
  sh -c "grep -q 'replicas' '$home/37/valores.yaml' && grep -q 'kubelet-insecure-tls' '$home/37/valores.yaml'"

fim "Componente instalado e atualizado pelo Helm, com histórico e valores registrados."
