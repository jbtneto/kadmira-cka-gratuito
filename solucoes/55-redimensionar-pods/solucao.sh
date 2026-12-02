#!/usr/bin/env bash
# Solução comentada do lab 55.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=tamanho

# 1) kubectl edit pod recusaria: resources de pod vivo só muda pelo sub-recurso resize.
kubectl -n $ns patch pod api --subresource resize --patch \
  '{"spec":{"containers":[{"name":"api","resources":{"requests":{"cpu":"200m"},"limits":{"cpu":"400m"}}}]}}'
#    spec mostra o desejado; status.containerStatuses[].resources mostra o que o kubelet já aplicou.
espera 60 sh -c "[ \"\$(kubectl -n $ns get pod api -o jsonpath='{.status.containerStatuses[0].resources.limits.cpu}')\" = 400m ]"
kubectl -n $ns get pod api -o jsonpath='{.status.containerStatuses[0].resources}{"\n"}'

# 2) O pod cache declara resizePolicy RestartContainer para memória: o kubelet reinicia o CONTAINER para aplicar.
#    O pod continua o mesmo (mesmo UID, mesmo IP); só a coluna RESTARTS sobe.
kubectl -n $ns get pod cache -o jsonpath='{.spec.containers[0].resizePolicy}{"\n"}'
kubectl -n $ns patch pod cache --subresource resize --patch \
  '{"spec":{"containers":[{"name":"cache","resources":{"limits":{"memory":"128Mi"}}}]}}'
espera 90 sh -c "[ \"\$(kubectl -n $ns get pod cache -o jsonpath='{.status.containerStatuses[0].resources.limits.memory}')\" = 128Mi ]"
espera 60 kubectl -n $ns wait --for=condition=Ready pod/cache --timeout=5s
kubectl -n $ns get pods
