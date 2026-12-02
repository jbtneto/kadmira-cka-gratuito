#!/usr/bin/env bash
# No primeiro worker: réplicas de um Deployment com PDB, um pod com emptyDir e um pod sem controlador.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() {
  kubectl uncordon "$W1" >/dev/null 2>&1 || true
  kubectl label node "$W1" manutencao- >/dev/null 2>&1 || true
  limpa_ns turno
  rm -rf "$home/23"
}
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/23"
kubectl create namespace turno
cat <<YAML | kubectl -n turno apply -f -
apiVersion: apps/v1
kind: Deployment
metadata: { name: caixa }
spec:
  replicas: 4
  selector: { matchLabels: { app: caixa } }
  template:
    metadata: { labels: { app: caixa } }
    spec:
      terminationGracePeriodSeconds: 2
      containers:
        - { name: caixa, image: $IMG_NGINX }
---
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata: { name: caixa-pdb }
spec:
  minAvailable: 3
  selector: { matchLabels: { app: caixa } }
---
apiVersion: apps/v1
kind: Deployment
metadata: { name: rascunho }
spec:
  replicas: 1
  selector: { matchLabels: { app: rascunho } }
  template:
    metadata: { labels: { app: rascunho } }
    spec:
      nodeSelector: { kubernetes.io/hostname: $W1 }
      terminationGracePeriodSeconds: 2
      containers:
        - name: rascunho
          image: $IMG_BUSYBOX
          command: ["sleep", "360000"]
          volumeMounts: [{ name: tmp, mountPath: /tmp/rascunho }]
      volumes:
        - { name: tmp, emptyDir: {} }
---
apiVersion: v1
kind: Pod
metadata: { name: avulso }
spec:
  nodeName: $W1
  terminationGracePeriodSeconds: 2
  containers:
    - { name: avulso, image: $IMG_BUSYBOX, command: ["sleep", "360000"] }
YAML
kubectl -n turno rollout status deploy/caixa --timeout=180s
kubectl -n turno wait --for=condition=Ready pod/avulso --timeout=120s
