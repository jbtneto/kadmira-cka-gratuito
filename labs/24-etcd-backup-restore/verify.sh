#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"

checa snapshot "Não achei um snapshot válido em /opt/backup/etcd-snapshot.db no nó $CP (testei com etcdutl snapshot status)." \
  no "$CP" etcdutl snapshot status /opt/backup/etcd-snapshot.db

restaurado() {
  no "$CP" grep -qE 'path: /var/lib/etcd-restore/?$' /etc/kubernetes/manifests/etcd.yaml &&
    no "$CP" test -d /var/lib/etcd-restore/member &&
    espera 30 kubectl --request-timeout=5s get --raw=/readyz
}
checa restaurado "O manifesto do etcd precisa montar /var/lib/etcd-restore (hostPath) e a API precisa responder." restaurado

dados() {
  kubectl -n loja get configmap pedidos && kubectl -n loja get deploy vitrine &&
    ! kubectl -n loja get configmap depois-do-backup
}
checa dados "O namespace loja precisa ter o ConfigMap pedidos e o Deployment vitrine, e NÃO pode ter o ConfigMap depois-do-backup." dados

fim "Restauração feita. Você trocou o banco de dados do cluster com ele no ar."
