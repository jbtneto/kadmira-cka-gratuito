#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=pico

requests() {
  igual "$(jp $ns deploy/calculo '{.spec.template.spec.containers[0].resources.requests.cpu}')" 50m &&
    igual "$(jp $ns deploy/calculo '{.spec.template.spec.containers[0].resources.limits.cpu}')" 100m
}
checa requests "O container do Deployment calculo precisa de requests.cpu 50m e limits.cpu 100m." requests

hpa() {
  igual "$(jp $ns hpa/calculo '{.spec.scaleTargetRef.name}')" calculo &&
    igual "$(jp $ns hpa/calculo '{.spec.minReplicas}')" 2 && igual "$(jp $ns hpa/calculo '{.spec.maxReplicas}')" 6 &&
    igual "$(jp $ns hpa/calculo '{.spec.metrics[0].resource.name}')" cpu &&
    igual "$(jp $ns hpa/calculo '{.spec.metrics[0].resource.target.averageUtilization}')" 50
}
checa hpa "Esperava o HPA calculo apontando para o Deployment calculo, com min 2, max 6 e alvo de 50% de CPU." hpa

metricas() {
  [ -n "$(jp $ns hpa/calculo '{.status.currentMetrics[0].resource.current.averageUtilization}')" ] &&
    [ "$(jp $ns hpa/calculo '{.status.currentReplicas}')" -gt 2 ]
}
checa metricas "O HPA ainda não leu a CPU ou ainda não passou de 2 réplicas. Depois de criar, espere um a dois minutos e confira kubectl -n pico get hpa." metricas

checa comportamento "spec.behavior.scaleDown.stabilizationWindowSeconds precisa ser 30." \
  igual "$(jp $ns hpa/calculo '{.spec.behavior.scaleDown.stabilizationWindowSeconds}')" 30

fim "O HPA está lendo CPU e escalando. Repare que ele parou no máximo: a carga deste lab não acaba."
