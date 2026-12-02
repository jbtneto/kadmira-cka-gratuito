#!/usr/bin/env bash
# Solução comentada do lab 88.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=malha

# 1) kube-proxy: DESIRED 0. O DaemonSet ganhou um nodeSelector (manutencao=concluida) que nenhum nó atende.
#    Sem kube-proxy, o ClusterIP de Services novos não vira regra em nó nenhum.
kubectl -n kube-system get ds kube-proxy
kubectl -n kube-system get ds kube-proxy -o jsonpath='{.spec.template.spec.nodeSelector}'; echo
kubectl -n kube-system patch ds kube-proxy --type=json -p='[{"op":"remove","path":"/spec/template/spec/nodeSelector/manutencao"}]'
kubectl -n kube-system rollout status ds/kube-proxy --timeout=180s

# 2) Service sem endpoints utilizáveis: o targetPort é o NOME "web", mas a porta do container se chama "http".
kubectl -n $ns get deploy painel -o jsonpath='{.spec.template.spec.containers[0].ports}'; echo
kubectl -n $ns patch svc painel --type=json -p='[{"op":"replace","path":"/spec/ports/0/targetPort","value":"http"}]'

# 3) A política manutencao-cliente seleciona o cliente com policyTypes Egress e nenhuma regra: bloqueia toda a
#    saída, inclusive o DNS. Era temporária; remove.
kubectl -n $ns describe networkpolicy manutencao-cliente | sed -n 1,12p
kubectl -n $ns delete networkpolicy manutencao-cliente

espera 60 sh -c "kubectl -n $ns exec cliente -- wget -q -T 4 -O- http://painel | grep -qi nginx"
kubectl -n $ns exec cliente -- wget -q -T 4 -O- http://painel | sed -n 1,4p
