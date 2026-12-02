#!/usr/bin/env bash
# Solução comentada do lab 61.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=espalha

cat <<'YAML' | kubectl -n $ns apply -f -
# 1) Anti-afinidade: "não me coloque num nó (topologyKey hostname) que já tenha um pod app=cache".
#    Com 2 workers livres cabem 2 réplicas; a terceira ficaria Pending.
apiVersion: apps/v1
kind: Deployment
metadata:
  name: cache
spec:
  replicas: 2
  selector:
    matchLabels: { app: cache }
  template:
    metadata:
      labels: { app: cache }
    spec:
      affinity:
        podAntiAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            - labelSelector:
                matchLabels: { app: cache }
              topologyKey: kubernetes.io/hostname
      terminationGracePeriodSeconds: 2
      containers:
        - { name: cache, image: busybox:1.37, command: ["sleep", "360000"] }
---
# 2) Afinidade: "coloque-me num nó que já tenha um pod app=banco".
apiVersion: v1
kind: Pod
metadata:
  name: colado
spec:
  affinity:
    podAffinity:
      requiredDuringSchedulingIgnoredDuringExecution:
        - labelSelector:
            matchLabels: { app: banco }
          topologyKey: kubernetes.io/hostname
  terminationGracePeriodSeconds: 2
  containers:
    - { name: colado, image: busybox:1.37, command: ["sleep", "360000"] }
---
# 3) Spread: a diferença de pods app=front entre os nós não passa de maxSkew.
#    Armadilha: por padrão, o nó do control plane entra na conta mesmo tendo taint (nodeTaintsPolicy: Ignore).
#    Ele fica com zero pods, a diferença para os workers chega a 2 e as réplicas 3 e 4 ficam Pending.
#    nodeTaintsPolicy: Honor tira da conta os nós cujo taint o pod não tolera.
apiVersion: apps/v1
kind: Deployment
metadata:
  name: front
spec:
  replicas: 4
  selector:
    matchLabels: { app: front }
  template:
    metadata:
      labels: { app: front }
    spec:
      topologySpreadConstraints:
        - maxSkew: 1
          topologyKey: kubernetes.io/hostname
          whenUnsatisfiable: DoNotSchedule
          nodeTaintsPolicy: Honor
          labelSelector:
            matchLabels: { app: front }
      terminationGracePeriodSeconds: 2
      containers:
        - { name: front, image: busybox:1.37, command: ["sleep", "360000"] }
YAML
kubectl -n $ns rollout status deploy/cache --timeout=120s
kubectl -n $ns rollout status deploy/front --timeout=120s
kubectl -n $ns wait --for=condition=Ready pod/colado --timeout=120s
kubectl -n $ns get pods -o wide
