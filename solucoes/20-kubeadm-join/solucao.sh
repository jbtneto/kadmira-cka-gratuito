#!/usr/bin/env bash
# Solução comentada do lab 20.
# ATENÇÃO: este lab só roda com o kind instalado e ainda não passou pelo teste automático (ver PRODUCAO.md).
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
export KUBECONFIG="$KUBEADM_KUBECONFIG"
cp="$KUBEADM_CLUSTER-control-plane"
w="$KUBEADM_CLUSTER-worker"

# 1) No control plane: gera um token novo e já imprime o comando completo (endereço, token e hash da CA).
#    Tokens valem 24 horas; por isso não adianta procurar o comando do dia da instalação.
join="$(docker exec "$cp" kubeadm token create --print-join-command)"
echo "$join"

# 2) No worker: roda o comando. O --ignore-preflight-errors=all é só por serem containers (ver enunciado).
docker exec "$w" sh -c "$join --ignore-preflight-errors=all"

# 3) O nó aparece como NotReady por alguns segundos, até o CNI configurar a rede dele.
espera 180 sh -c "kubectl get node $w --no-headers | grep -qw Ready"

# 4) O papel que aparece em ROLES é só um label.
kubectl label node "$w" node-role.kubernetes.io/worker=

# 5) Validade dos certificados: um ano por padrão; o upgrade com kubeadm renova.
docker exec "$cp" kubeadm certs check-expiration > "$home/20/certificados.txt"
kubectl get nodes
