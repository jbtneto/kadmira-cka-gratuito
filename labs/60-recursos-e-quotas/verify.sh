#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=cota

enorme() {
  local cpu
  igual "$(jp $ns pod/enorme '{.status.phase}')" Running || return 1
  cpu="$(jp $ns pod/enorme '{.spec.containers[0].resources.requests.cpu}')"
  case "$cpu" in *m) [ "${cpu%m}" -le 500 ] ;; *) return 1 ;; esac
}
checa enorme "O pod enorme precisa estar Running com requests.cpu de no máximo 500m (o enunciado pede 100m)." enorme

lr() {
  local l='{.spec.limits[?(@.type=="Container")]'
  igual "$(jp $ns limitrange/padroes "$l.defaultRequest.cpu}")" 100m && igual "$(jp $ns limitrange/padroes "$l.defaultRequest.memory}")" 64Mi &&
    igual "$(jp $ns limitrange/padroes "$l.default.cpu}")" 200m && igual "$(jp $ns limitrange/padroes "$l.default.memory}")" 128Mi
}
checa limitrange "O LimitRange padroes (namespace cota) precisa, para Container, de defaultRequest cpu 100m e memory 64Mi, e default cpu 200m e memory 128Mi." lr

quota() {
  igual "$(jp $ns quota/teto '{.spec.hard.pods}')" 5 && igual "$(jp $ns quota/teto '{.spec.hard.requests\.cpu}')" 1 &&
    igual "$(jp $ns quota/teto '{.spec.hard.requests\.memory}')" 1Gi
}
checa quota "A ResourceQuota teto (namespace cota) precisa de pods=5, requests.cpu=1 e requests.memory=1Gi." quota

lotado() {
  igual "$(jp cota-cheia deploy/lotado '{.status.readyReplicas}')" 4 && [ -n "$(kubectl -n cota-cheia get quota -o name)" ]
}
checa lotado "O Deployment lotado (namespace cota-cheia) precisa de 4 réplicas prontas, e o namespace precisa continuar com uma quota." lotado

prioridade() {
  igual "$(kubectl get priorityclass critico -o jsonpath='{.value}')" 100000 &&
    igual "$(jp $ns pod/pagamento '{.spec.priorityClassName}')" critico && igual "$(jp $ns pod/pagamento '{.status.phase}')" Running
}
checa prioridade "Esperava a PriorityClass critico com valor 100000 e o pod pagamento (Running, namespace cota) usando priorityClassName critico." prioridade

fim "Request reserva, limit segura, LimitRange dá o padrão e a quota fecha a conta do namespace."
