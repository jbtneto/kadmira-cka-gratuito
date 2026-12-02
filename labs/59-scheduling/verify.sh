#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=agenda
nos_de() { kubectl -n $ns get pods -l "$1" --field-selector=status.phase=Running -o jsonpath='{range .items[*]}{.spec.nodeName}{"\n"}{end}' | sort -u; }

relatorio() {
  igual "$(jp $ns deploy/relatorio '{.spec.template.spec.nodeSelector.disco}')" ssd &&
    igual "$(jp $ns deploy/relatorio '{.status.readyReplicas}')" 1 && igual "$(nos_de app=relatorio)" "$W1"
}
checa relatorio "O relatorio precisa manter nodeSelector disco=ssd e rodar no nó $W1 (o label vai no nó)." relatorio

treino() {
  igual "$(jp $ns deploy/treino '{.status.readyReplicas}')" 2 && igual "$(nos_de app=treino)" "$W2" &&
    jp $ns deploy/treino '{.spec.template.spec.tolerations}' | grep -q dedicado &&
    jp $ns deploy/treino '{.spec.template.spec.affinity.nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution}' | grep -q hardware &&
    kubectl get node "$W2" -o jsonpath='{.spec.taints}' | grep -q dedicado
}
checa treino "Esperava o Deployment treino (label app=treino) com 2 réplicas prontas, todas em $W2, usando toleration para o taint dedicado e nodeAffinity obrigatória por hardware=gpu. O taint do nó deve continuar lá." treino

direto() { igual "$(jp $ns pod/direto '{.status.phase}')" Running && igual "$(jp $ns pod/direto '{.spec.nodeName}')" "$W1"; }
checa direto "O pod direto precisa estar Running no nó $W1, com spec.nodeName definido." direto

fim "Seletor, afinidade, taint e nodeName: quatro jeitos de decidir onde um pod roda."
