#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=turno

checa drain "O pod avulso ainda existe: o nó $W1 não foi esvaziado por completo (um drain com --force remove pods sem controlador)." \
  sh -c "! kubectl -n $ns get pod avulso"

devolvido() {
  [ "$(kubectl get node "$W1" -o jsonpath='{.spec.unschedulable}')" != true ] &&
    igual "$(kubectl get node "$W1" -o jsonpath='{.metadata.labels.manutencao}')" feita
}
checa devolvido "O nó $W1 precisa estar sem cordon e com o label manutencao=feita." devolvido

checa aplicacao "O Deployment caixa precisa das 4 réplicas prontas." igual "$(jp $ns deploy/caixa '{.status.readyReplicas}')" 4

checa pdb "O arquivo ~/cka/23/interrupcoes.txt precisa ter o número de interrupções permitidas pelo caixa-pdb agora." \
  igual "$(tr -d '[:space:]' < "$home/23/interrupcoes.txt" 2>/dev/null)" "$(jp $ns pdb/caixa-pdb '{.status.disruptionsAllowed}')"

fim "Manutenção feita sem derrubar a aplicação: drain, trabalho no nó, uncordon."
