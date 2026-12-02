#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=vitrine
criar() {
  igual "$(jp $ns deploy/web '{.status.readyReplicas}')" 3 &&
    igual "$(jp $ns deploy/web '{.spec.template.spec.containers[0].image}')" "$IMG_NGINX" &&
    igual "$(kubectl -n $ns get pods -l app=web,camada=front --field-selector=status.phase=Running --no-headers 2>/dev/null | wc -l | tr -d ' ')" 3
}
checa criar "Esperava o Deployment web com 3 réplicas prontas de nginx:1.27-alpine, e os 3 pods com o label camada=front." criar
replicaset() { # pod em Terminating não conta: quem clica em Validar logo depois de apagar os pods não é reprovado por eles
  igual "$(jp $ns rs/fila '{.status.readyReplicas}')" 2 &&
    igual "$(kubectl -n $ns get pods -l app=fila -o go-template='{{range .items}}{{if not .metadata.deletionTimestamp}}{{(index .spec.containers 0).image}}{{"\n"}}{{end}}{{end}}' | sort -u)" "$IMG_BUSYBOX"
}
checa replicaset "O ReplicaSet fila precisa ter 2 pods prontos, todos com a imagem busybox:1.37. Pods criados antes da correção continuam com a imagem antiga." replicaset
checa escalar "O Deployment api precisa ter 4 réplicas prontas." igual "$(jp $ns deploy/api '{.status.readyReplicas}')" 4
fim "Deployment criado, ReplicaSet consertado e aplicação escalada."
