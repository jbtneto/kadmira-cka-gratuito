#!/usr/bin/env bash
# Prepara dados para proteger e deixa etcdctl/etcdutl no nó do control plane, como na prova.
# Precisa de internet na primeira vez (baixa o release do etcd para dentro do nó).
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
M=/etc/kubernetes/manifests/etcd.yaml
limpar() {
  # Se o manifesto foi alterado, volta o original (guardado fora da pasta de manifestos) e espera a API.
  if no "$CP" test -f /opt/backup/etcd.yaml.orig && ! no "$CP" cmp -s /opt/backup/etcd.yaml.orig "$M"; then
    no "$CP" cp /opt/backup/etcd.yaml.orig "$M"
    sleep 20
    reinicia_control_plane
  fi
  espera 240 kubectl --request-timeout=5s get --raw=/readyz
  no "$CP" rm -rf /var/lib/etcd-restore /opt/backup
  limpa_ns loja
}
limpar
[ "${1:-}" = limpar ] && exit 0

garante_etcdctl
no "$CP" mkdir -p /opt/backup
no "$CP" cp "$M" /opt/backup/etcd.yaml.orig

kubectl create namespace loja
kubectl -n loja create deployment vitrine --image="$IMG_NGINX" --replicas=2
kubectl -n loja create configmap pedidos --from-literal=total=1287 --from-literal=ultimo=2026-11-16
kubectl -n loja rollout status deploy/vitrine --timeout=120s
