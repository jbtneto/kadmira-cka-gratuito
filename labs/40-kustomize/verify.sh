#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=producao
ov="$home/40/overlays/producao"

overlay() {
  [ -f "$ov/kustomization.yaml" ] && kubectl kustomize "$ov" &&
    [ "$(cd "$home/40/base" && cksum deployment.yaml service.yaml kustomization.yaml)" = "$(cat "$home/40/.base.cksum")" ]
}
checa overlay "O overlay precisa existir em ~/cka/40/overlays/producao, construir com kubectl kustomize e deixar os arquivos da base como estavam." overlay

aplicado() {
  igual "$(jp $ns deploy/prod-web '{.spec.replicas}')" 3 && igual "$(jp $ns deploy/prod-web '{.status.readyReplicas}')" 3 &&
    igual "$(jp $ns deploy/prod-web '{.metadata.labels.ambiente}')" producao &&
    kubectl -n $ns get svc prod-web && [ -n "$(jp $ns endpoints/prod-web '{.subsets[*].addresses[*].ip}')" ]
}
checa aplicado "Esperava o Deployment prod-web (3 réplicas prontas, label ambiente=producao) e o Service prod-web com endpoints, em producao." aplicado

checa limite "O container web do prod-web precisa ter resources.limits.memory de 128Mi." \
  igual "$(jp $ns deploy/prod-web '{.spec.template.spec.containers[?(@.name=="web")].resources.limits.memory}')" 128Mi

config() {
  local cm
  cm="$(jp $ns deploy/prod-web '{.spec.template.spec.containers[0].envFrom[0].configMapRef.name}')"
  echo "$cm" | grep -qE '^prod-app-config-[a-z0-9]+$' &&
    igual "$(jp $ns "configmap/$cm" '{.data.MODO}')" producao && igual "$(jp $ns "configmap/$cm" '{.data.COR}')" azul
}
checa config "O Deployment precisa usar um ConfigMap gerado (prod-app-config-<hash>) com MODO=producao e COR=azul (herdado da base)." config

fim "Overlay aplicado. A base não mudou uma linha, e produção ficou diferente."
