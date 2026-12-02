#!/usr/bin/env bash
# Solução comentada do lab 59.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=agenda

# 1) "0/3 nodes are available: ... didn't match Pod's node affinity/selector". O Deployment está certo; falta o label.
kubectl label node "$W1" disco=ssd
kubectl -n $ns rollout status deploy/relatorio --timeout=120s

# 2) Toleration deixa o pod ENTRAR no nó com taint; não obriga a ir para lá. Quem obriga é a affinity.
cat <<'YAML' | kubectl -n $ns apply -f -
apiVersion: apps/v1
kind: Deployment
metadata:
  name: treino
spec:
  replicas: 2
  selector:
    matchLabels: { app: treino }
  template:
    metadata:
      labels: { app: treino }
    spec:
      tolerations:
        - { key: dedicado, operator: Equal, value: gpu, effect: NoSchedule }
      affinity:
        nodeAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            nodeSelectorTerms:
              - matchExpressions:
                  - { key: hardware, operator: In, values: ["gpu"] }
      terminationGracePeriodSeconds: 2
      containers:
        - name: treino
          image: busybox:1.37
          command: ["sleep", "360000"]
YAML
kubectl -n $ns rollout status deploy/treino --timeout=120s

# 3) nodeName fura o scheduler: o kubelet daquele nó assume o pod direto. Não respeita taint nem recursos.
kubectl -n $ns run direto --image=busybox:1.37 --overrides="{\"spec\":{\"nodeName\":\"$W1\"}}" --command -- sleep 360000
kubectl -n $ns wait --for=condition=Ready pod/direto --timeout=120s
