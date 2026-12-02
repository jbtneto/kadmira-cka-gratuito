#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=banco

headless() {
  igual "$(jp $ns svc/db '{.spec.clusterIP}')" None && igual "$(jp $ns svc/db '{.spec.selector.app}')" db &&
    igual "$(jp $ns svc/db '{.spec.ports[0].port}')" 80
}
checa headless "O Service db precisa ser headless (clusterIP: None), selecionar app=db e ter a porta 80." headless

sts() {
  igual "$(jp $ns sts/db '{.spec.serviceName}')" db &&
    igual "$(jp $ns sts/db '{.spec.volumeClaimTemplates[0].metadata.name}')" dados &&
    igual "$(jp $ns sts/db '{.spec.volumeClaimTemplates[0].spec.resources.requests.storage}')" 50Mi &&
    jp $ns sts/db '{.spec.template.spec.containers[0].volumeMounts[*].mountPath}' | grep -q '/usr/share/nginx/html' &&
    igual "$(jp $ns sts/db '{.status.readyReplicas}')" "$(jp $ns sts/db '{.spec.replicas}')" &&
    igual "$(jp $ns pod/db-0 '{.status.phase}')" Running && igual "$(jp $ns pvc/dados-db-0 '{.status.phase}')" Bound
}
checa statefulset "O StatefulSet db precisa usar serviceName db, um volumeClaimTemplate chamado dados (50Mi) montado em /usr/share/nginx/html, e estar com todos os pods prontos." sts

checa dns "O arquivo ~/cka/50/db-1.txt precisa ter a resolução de db-1.db.banco.svc.cluster.local com o IP do pod db-1." \
  sh -c "grep -q 'db-1.db.banco.svc.cluster.local' '$home/50/db-1.txt' && grep -q '$(jp $ns pod/db-1 '{.status.podIP}')' '$home/50/db-1.txt'"

reduzir() {
  igual "$(jp $ns sts/db '{.spec.replicas}')" 2 && ! kubectl -n $ns get pod db-2 >/dev/null 2>&1 &&
    igual "$(jp $ns pvc/dados-db-2 '{.status.phase}')" Bound
}
checa reduzir "O StatefulSet precisa estar com 2 réplicas, sem o pod db-2, e com o PVC dados-db-2 ainda existindo." reduzir

fim "Pods com nome, ordem e disco próprios: é isso que um StatefulSet entrega e um Deployment não."
