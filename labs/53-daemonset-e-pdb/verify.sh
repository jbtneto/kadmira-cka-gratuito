#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=vigia

pdb() {
  igual "$(jp $ns pdb/atendimento-pdb '{.spec.minAvailable}')" 2 &&
    igual "$(jp $ns pdb/atendimento-pdb '{.spec.selector.matchLabels.app}')" atendimento &&
    [ "$(jp $ns pdb/atendimento-pdb '{.status.expectedPods}')" -ge 3 ]
}
checa pdb "Esperava o PDB atendimento-pdb com minAvailable 2 e seletor app=atendimento (cobrindo os 3 pods)." pdb

todos() {
  local nos
  nos="$(kubectl get nodes --no-headers | wc -l | tr -d ' ')"
  igual "$(jp $ns ds/coletor-logs '{.status.desiredNumberScheduled}')" "$nos" && igual "$(jp $ns ds/coletor-logs '{.status.numberReady}')" "$nos"
}
checa todos-os-nos "O DaemonSet coletor-logs precisa ter um pod pronto em cada nó do cluster, incluindo o control plane (toleration)." todos

ssd() {
  local n
  n="$(kubectl get nodes -l disco=ssd --no-headers | wc -l | tr -d ' ')"
  igual "$(jp $ns ds/agente-ssd '{.spec.template.spec.nodeSelector.disco}')" ssd &&
    igual "$(jp $ns ds/agente-ssd '{.status.desiredNumberScheduled}')" "$n" && igual "$(jp $ns ds/agente-ssd '{.status.numberReady}')" "$n"
}
checa so-ssd "O DaemonSet agente-ssd precisa usar nodeSelector disco=ssd e ter um pod pronto em cada nó com esse label (e em nenhum outro)." ssd

fim "Um pod por nó quando o trabalho é do nó; um orçamento de interrupção quando o trabalho não pode parar."
