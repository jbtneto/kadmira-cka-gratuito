#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=alocacao
obrigatoria() {
  igual "$(jp $ns deploy/banco '{.status.readyReplicas}')" 2 &&
    igual "$(kubectl -n $ns get pods -l app=banco -o jsonpath='{range .items[*]}{.spec.nodeName}{"\n"}{end}' | sort -u)" "$W1" &&
    jp $ns deploy/banco '{.spec.template.spec.affinity.nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution.nodeSelectorTerms[*].matchExpressions[*]}' | grep -q '"key":"disco"'
}
checa obrigatoria "O Deployment banco precisa ter 2 réplicas prontas, todas no nó com disco=ssd, por nodeAffinity obrigatória (não por nodeSelector nem nodeName)." obrigatoria
preferida() {
  igual "$(jp $ns pod/relatorio '{.spec.affinity.nodeAffinity.preferredDuringSchedulingIgnoredDuringExecution[0].weight}')" 50 &&
    jp $ns pod/relatorio '{.spec.affinity.nodeAffinity.preferredDuringSchedulingIgnoredDuringExecution[0].preference.matchExpressions[0]}' | grep -q '"key":"zona"' &&
    [ -z "$(jp $ns pod/relatorio '{.spec.affinity.nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution}')" ] &&
    igual "$(jp $ns pod/relatorio '{.status.phase}')" Running
}
checa preferida "O pod relatorio precisa ter afinidade PREFERIDA (peso 50) pela chave zona, sem regra obrigatória, e estar Running." preferida
exclusao() {
  igual "$(jp $ns pod/ferramenta '{.spec.affinity.nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution.nodeSelectorTerms[0].matchExpressions[0].operator}')" NotIn &&
    igual "$(jp $ns pod/ferramenta '{.spec.nodeName}')" "$W1" && igual "$(jp $ns pod/ferramenta '{.status.phase}')" Running
}
checa exclusao "O pod ferramenta precisa usar o operador NotIn com disco=hdd e estar rodando fora do nó hdd." exclusao
fim "Afinidade obrigatória, preferida e por exclusão no lugar."
