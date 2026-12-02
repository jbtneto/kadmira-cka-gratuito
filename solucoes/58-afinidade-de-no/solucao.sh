#!/usr/bin/env bash
# Solução comentada do lab 58.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"

cat <<YAML | kubectl -n alocacao apply -f -
# 1) Obrigatória: required...IgnoredDuringExecution. Se nenhum nó servir, o pod fica Pending.
apiVersion: apps/v1
kind: Deployment
metadata: { name: banco }
spec:
  replicas: 2
  selector: { matchLabels: { app: banco } }
  template:
    metadata: { labels: { app: banco } }
    spec:
      terminationGracePeriodSeconds: 1
      affinity:
        nodeAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            nodeSelectorTerms:
              - matchExpressions:
                  - { key: disco, operator: In, values: [ssd] }
      containers:
        - { name: banco, image: $IMG_BUSYBOX, command: [sleep, "360000"] }
---
# 2) Preferida: uma lista com peso (1 a 100). O scheduler soma pontos; não é garantia.
apiVersion: v1
kind: Pod
metadata: { name: relatorio }
spec:
  affinity:
    nodeAffinity:
      preferredDuringSchedulingIgnoredDuringExecution:
        - weight: 50
          preference:
            matchExpressions:
              - { key: zona, operator: In, values: [b] }
  containers:
    - { name: relatorio, image: $IMG_BUSYBOX, command: [sleep, "360000"] }
---
# 3) NotIn exclui. Nó sem o label disco também passa: NotIn é verdadeiro quando a chave não existe.
apiVersion: v1
kind: Pod
metadata: { name: ferramenta }
spec:
  affinity:
    nodeAffinity:
      requiredDuringSchedulingIgnoredDuringExecution:
        nodeSelectorTerms:
          - matchExpressions:
              - { key: disco, operator: NotIn, values: [hdd] }
  containers:
    - { name: ferramenta, image: $IMG_BUSYBOX, command: [sleep, "360000"] }
YAML
kubectl -n alocacao rollout status deploy/banco --timeout=120s
kubectl -n alocacao wait --for=condition=Ready pod/relatorio pod/ferramenta --timeout=120s
kubectl -n alocacao get pods -o wide
