#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"

no_pronto() {
  igual "$(kubectl get node "$W1" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}')" True &&
    igual "$(no "$W1" systemctl is-active kubelet)" active && igual "$(no "$W1" systemctl is-enabled kubelet)" enabled
}
checa no-pronto "O nó $W1 precisa estar Ready, com o serviço kubelet ativo (is-active) e habilitado para subir no boot (is-enabled)." no_pronto

checa agendavel "O nó $W2 ainda está com agendamento desabilitado (cordon)." \
  sh -c "[ -z \"\$(kubectl get node $W2 -o jsonpath='{.spec.unschedulable}')\" ] || [ \"\$(kubectl get node $W2 -o jsonpath='{.spec.unschedulable}')\" = false ]"

checa ronda "O Deployment ronda (namespace plantao) precisa das 4 réplicas prontas." \
  igual "$(jp plantao deploy/ronda '{.status.readyReplicas}')" 4

fim "Nó de volta. systemctl e journalctl resolvem a maior parte dos problemas de kubelet."
