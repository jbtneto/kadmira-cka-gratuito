#!/usr/bin/env bash
# Dois defeitos no manifesto do kube-apiserver: porta do etcd errada e caminho da CA de clientes errado.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
MAN=/etc/kubernetes/manifests/kube-apiserver.yaml
BKP=/opt/cka-backup-48
limpar() {
  if no "$CP" test -f "$BKP/kube-apiserver.yaml"; then
    no "$CP" sh -c "cp $BKP/kube-apiserver.yaml $MAN && rm -rf $BKP"
    sleep 15
  fi
  espera 300 kubectl --request-timeout=5s get --raw=/readyz
  limpa_ns socorro
}
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace socorro
kubectl -n socorro create deployment prova --image="$IMG_BUSYBOX" --replicas=1 -- sleep 360000
kubectl -n socorro rollout status deploy/prova --timeout=120s
kubectl -n socorro scale deploy prova --replicas=2
no "$CP" sh -c "mkdir -p $BKP && cp $MAN $BKP/
  sed -i 's#\(--etcd-servers=https://127.0.0.1\):2379#\1:2389#' $MAN
  sed -i 's#\(--client-ca-file=.*\)\.crt#\1-nova.crt#' $MAN"
# Espera a API cair de fato.
espera 180 sh -c "! kubectl --request-timeout=3s get --raw=/readyz"
