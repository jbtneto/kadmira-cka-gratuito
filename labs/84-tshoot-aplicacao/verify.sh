#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=pane
pronto() { igual "$(jp $ns "deploy/$1" '{.status.readyReplicas}')" "$2" && igual "$(jp $ns "deploy/$1" '{.status.updatedReplicas}')" "$2"; }

front() { pronto front 2 && jp $ns deploy/front '{.spec.template.spec.containers[0].image}' | grep -q '^nginx:'; }
checa front "O front precisa de 2 réplicas prontas, ainda usando uma imagem nginx." front

api() {
  pronto api 1 && jp $ns deploy/api '{.spec.template.spec.volumes[0].persistentVolumeClaim.claimName}' | grep -q . &&
    igual "$(jp $ns "pvc/$(jp $ns deploy/api '{.spec.template.spec.volumes[0].persistentVolumeClaim.claimName}')" '{.status.phase}')" Bound
}
checa api "A api precisa ficar pronta mantendo um volume persistente (PVC ligado). Remover o volume não vale." api

um_pod_fila() { [ "$(kubectl -n $ns get pods -l app=fila --no-headers 2>/dev/null | wc -l | tr -d ' ')" = 1 ]; }
reinicios_fila() { kubectl -n $ns get pods -l app=fila -o jsonpath='{.items[*].status.containerStatuses[0].restartCount}'; }
fila() {
  local a b
  pronto fila 1 || return 1
  [ -n "$(kubectl -n $ns exec deploy/fila -- printenv FILA_MODO 2>/dev/null)" ] || return 1
  espera 40 um_pod_fila || return 1
  a="$(reinicios_fila)"
  sleep 8
  b="$(reinicios_fila)"
  igual "$a" "$b"
}
checa fila "A fila precisa ficar pronta, com a variável FILA_MODO definida, sem reiniciar." fila

checa servico "O Service front ainda não entrega a página do nginx (testei com curl no ClusterIP)." \
  sh -c "docker exec -i $CP curl -s -m 5 http://$(jp $ns svc/front '{.spec.clusterIP}')/ | grep -qi nginx"

fim "Quatro sintomas, quatro causas. O método foi o mesmo: status, describe, logs."
