#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=entregas

rollback() {
  igual "$(jp $ns deploy/painel '{.spec.template.spec.containers[0].image}')" "$IMG_NGINX" &&
    igual "$(jp $ns deploy/painel '{.status.readyReplicas}')" 4 &&
    igual "$(jp $ns deploy/painel '{.status.updatedReplicas}')" 4 &&
    ! kubectl -n $ns get pods --no-headers | grep -qE 'ImagePull|ErrImage'
}
checa rollback "O painel precisa estar com a imagem $IMG_NGINX, 4 réplicas prontas e nenhum pod com erro de imagem." rollback

estrategia() {
  igual "$(jp $ns deploy/painel '{.spec.strategy.type}')" RollingUpdate &&
    igual "$(jp $ns deploy/painel '{.spec.strategy.rollingUpdate.maxSurge}')" 1 &&
    igual "$(jp $ns deploy/painel '{.spec.strategy.rollingUpdate.maxUnavailable}')" 0
}
checa estrategia "A estratégia precisa ser RollingUpdate com maxSurge 1 e maxUnavailable 0." estrategia

nova() {
  igual "$(jp $ns deploy/painel '{.spec.template.spec.containers[0].env[?(@.name=="VERSAO")].value}')" 2 &&
    [ "$(jp $ns deploy/painel '{.metadata.annotations.deployment\.kubernetes\.io/revision}')" -ge 4 ] &&
    igual "$(jp $ns deploy/painel '{.status.updatedReplicas}')" 4 && igual "$(jp $ns deploy/painel '{.status.readyReplicas}')" 4
}
checa nova-versao "Esperava VERSAO=2 no container, depois do rollback (revisão 4 ou maior), com as 4 réplicas atualizadas e prontas." nova

checa historico "O arquivo ~/cka/45/historico.txt precisa ter a saída do rollout history." grep -q REVISION "$home/45/historico.txt"

fim "Rollback feito e nova versão no ar sem ficar com menos de 4 réplicas em nenhum momento."
