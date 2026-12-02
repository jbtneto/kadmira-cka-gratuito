#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=prioridade
pc() { kubectl get priorityclass "$1" -o jsonpath="$2" 2>/dev/null; }
classes() {
  igual "$(pc critica '{.value}')" 100000 && igual "$(pc baixa '{.value}')" 100 &&
    igual "$(pc baixa '{.preemptionPolicy}')" Never && [ "$(pc critica '{.globalDefault}')" != true ] && [ "$(pc baixa '{.globalDefault}')" != true ]
}
checa classes "Esperava a PriorityClass critica (valor 100000) e a baixa (valor 100, preemptionPolicy Never), nenhuma com globalDefault." classes
critica() {
  igual "$(jp $ns deploy/pagamentos '{.status.readyReplicas}')" 2 &&
    igual "$(kubectl -n $ns get pods -l app=pagamentos -o jsonpath='{range .items[*]}{.spec.priority}{"\n"}{end}' | sort -u)" 100000
}
checa critica "Os 2 pods do Deployment pagamentos precisam estar prontos com priority 100000 (priorityClassName: critica no template)." critica
lote() { igual "$(jp $ns pod/lote '{.spec.priorityClassName}')" baixa && igual "$(jp $ns pod/lote '{.spec.preemptionPolicy}')" Never && igual "$(jp $ns pod/lote '{.status.phase}')" Running; }
checa lote "O pod lote precisa estar Running com priorityClassName baixa." lote
fim "Prioridades definidas: a carga crítica entra na frente, a de lote espera sem derrubar ninguém."
