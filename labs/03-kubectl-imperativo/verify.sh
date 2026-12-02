#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=treino

pod_ok() {
  igual "$(jp $ns pod/web '{.status.phase}')" Running &&
    igual "$(jp $ns pod/web '{.metadata.labels.camada}')" front &&
    jp $ns pod/web '{.spec.containers[0].image}' | grep -q nginx
}
checa pod-web "O pod web precisa existir em treino, estar Running, usar nginx e ter o label camada=front." pod_ok

deploy_ok() {
  igual "$(jp $ns deploy/api '{.spec.replicas}')" 3 &&
    igual "$(jp $ns deploy/api '{.status.readyReplicas}')" 3 &&
    igual "$(jp $ns svc/api '{.spec.ports[0].port}')" 80 &&
    [ -n "$(jp $ns endpoints/api '{.subsets[*].addresses[*].ip}')" ]
}
checa deploy-api "O Deployment api precisa de 3 réplicas prontas e de um Service api na porta 80 com endpoints." deploy_ok

job_ok() {
  local f="$home/03/job.yaml"
  [ -s "$f" ] && kubectl apply --dry-run=client -f "$f" -o jsonpath='{.kind}/{.metadata.name}' | grep -qx 'Job/relatorio' &&
    ! kubectl get job relatorio -A --field-selector metadata.name=relatorio 2>/dev/null | grep -q relatorio
}
checa job-yaml "O arquivo ~/cka/03/job.yaml precisa conter um Job chamado relatorio, e o Job não deve existir no cluster." job_ok

nos_ok() {
  local f="$home/03/nos.txt" n v
  [ -s "$f" ] || return 1
  kubectl get nodes -o jsonpath='{range .items[*]}{.metadata.name}{" "}{.status.nodeInfo.kubeletVersion}{"\n"}{end}' |
    while read -r n v; do grep -qE "^$n[[:space:]]+$v[[:space:]]*\$" "$f" || exit 1; done
}
checa nos-versao "O arquivo ~/cka/03/nos.txt precisa ter uma linha por nó, com o nome e a versão do kubelet." nos_ok

fim "Muito bem. Esse é o ritmo que a prova pede: criar sem abrir o editor sempre que der."
