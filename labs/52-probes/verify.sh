#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=central
c='{.spec.template.spec.containers[0]'

probes() {
  igual "$(jp $ns deploy/atendimento "$c.readinessProbe.httpGet.port}")" 80 &&
    igual "$(jp $ns deploy/atendimento "$c.readinessProbe.httpGet.path}")" / &&
    igual "$(jp $ns deploy/atendimento "$c.livenessProbe.httpGet.port}")" 80 &&
    igual "$(jp $ns deploy/atendimento "$c.livenessProbe.httpGet.path}")" / &&
    igual "$(jp $ns deploy/atendimento '{.status.readyReplicas}')" 3 && igual "$(jp $ns deploy/atendimento '{.status.updatedReplicas}')" 3
}
checa probes "O atendimento precisa de readinessProbe e livenessProbe httpGet em / na porta 80, com as 3 réplicas atualizadas e prontas." probes

# Conta os reinícios só depois que sobrar um pod (o antigo pode estar terminando logo após a correção).
um_pod() { [ "$(kubectl -n $ns get pods -l app=faturamento --no-headers 2>/dev/null | wc -l | tr -d ' ')" = 1 ]; }
reinicios() { kubectl -n $ns get pods -l app=faturamento -o jsonpath='{.items[*].status.containerStatuses[0].restartCount}'; }
travado() {
  local antes depois
  igual "$(jp $ns deploy/faturamento '{.status.readyReplicas}')" 1 || return 1
  [ -n "$(jp $ns deploy/faturamento "$c.livenessProbe}")" ] || return 1
  espera 40 um_pod || return 1
  antes="$(reinicios)"
  sleep 12
  depois="$(reinicios)"
  igual "$antes" "$depois"
}
checa travado "O faturamento precisa ficar Ready, manter uma livenessProbe e parar de reiniciar (observei por 12 segundos)." travado

fim "Agora o cluster sabe quando cada aplicação está pronta e quando precisa ser reiniciada."
