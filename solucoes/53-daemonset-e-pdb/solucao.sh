#!/usr/bin/env bash
# Solução comentada do lab 53.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=vigia

# 1) PDB: vale para remoções voluntárias (drain, eviction), não para queda de nó.
kubectl -n $ns create poddisruptionbudget atendimento-pdb --selector=app=atendimento --min-available=2

# 2) e 3) DaemonSet: parte de um Deployment gerado, troca o kind e tira replicas e strategy.
#    A toleration deixa o pod entrar no control plane; o nodeSelector restringe aos nós com o label.
cat <<'YAML' | kubectl -n $ns apply -f -
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: coletor-logs
spec:
  selector:
    matchLabels: { app: coletor-logs }
  template:
    metadata:
      labels: { app: coletor-logs }
    spec:
      tolerations:
        - key: node-role.kubernetes.io/control-plane
          operator: Exists
          effect: NoSchedule
      terminationGracePeriodSeconds: 2
      containers:
        - name: coletor
          image: busybox:1.37
          command: ["sleep", "360000"]
---
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: agente-ssd
spec:
  selector:
    matchLabels: { app: agente-ssd }
  template:
    metadata:
      labels: { app: agente-ssd }
    spec:
      nodeSelector:
        disco: ssd
      terminationGracePeriodSeconds: 2
      containers:
        - name: agente
          image: busybox:1.37
          command: ["sleep", "360000"]
YAML
kubectl -n $ns rollout status ds/coletor-logs --timeout=180s
kubectl -n $ns rollout status ds/agente-ssd --timeout=180s
kubectl -n $ns get ds,pdb
