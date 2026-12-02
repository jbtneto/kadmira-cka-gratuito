#!/usr/bin/env bash
# Solução comentada do lab 62.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=prioridade

# 1) PriorityClass é recurso do cluster. Valor maior = mais importante. As do sistema ficam acima de 2 bilhões.
kubectl create priorityclass critica --value=100000 --description="cargas que não podem esperar"
#    preemptionPolicy Never: o pod fica na frente da fila, mas não derruba ninguém para entrar.
kubectl create priorityclass baixa --value=100 --preemption-policy=Never --description="lote"
kubectl get priorityclass

# 2) No Deployment, o campo vai no template. O rollout recria os pods já com a prioridade.
kubectl -n $ns patch deployment pagamentos -p '{"spec":{"template":{"spec":{"priorityClassName":"critica"}}}}'
kubectl -n $ns rollout status deploy/pagamentos --timeout=120s

# 3) Pod solto: o YAML precisa do campo. O valor numérico (spec.priority) é preenchido pela API.
kubectl -n $ns run lote --image="$IMG_BUSYBOX" --overrides='{"spec":{"priorityClassName":"baixa"}}' --command -- sleep 360000
kubectl -n $ns wait --for=condition=Ready pod/lote --timeout=120s
kubectl -n $ns get pods -o custom-columns=NOME:.metadata.name,CLASSE:.spec.priorityClassName,VALOR:.spec.priority
