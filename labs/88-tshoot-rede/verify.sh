#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=malha

proxy() {
  local nos
  nos="$(kubectl get nodes --no-headers | wc -l | tr -d ' ')"
  igual "$(jp kube-system ds/kube-proxy '{.status.numberReady}')" "$nos"
}
checa kube-proxy "O DaemonSet kube-proxy precisa ter um pod pronto em cada nó." proxy

checa endpoints "O Service painel não tem endpoints prontos com porta definida." \
  sh -c "kubectl -n $ns get endpointslices -l kubernetes.io/service-name=painel -o jsonpath='{.items[*].ports[*].port}' | grep -qw 80"

checa conecta "O pod cliente ainda não recebe a página do painel em http://painel (testei com wget de dentro dele)." \
  sh -c "kubectl -n $ns exec cliente -- wget -q -T 4 -O- http://painel 2>/dev/null | grep -qi nginx"

fim "Três camadas, três defeitos: regra de rede no nó, ligação do Service com o pod e política de rede."
