#!/usr/bin/env bash
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
# Um pod com imagem sem shell (pause) e outro que termina com erro logo ao iniciar.
limpar() { limpa_ns depura; rm -rf "$home/83"; }
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/83"
kubectl create namespace depura
cat <<YAML | kubectl -n depura apply -f -
apiVersion: v1
kind: Pod
metadata: { name: minimo }
spec:
  containers:
    - { name: app, image: registry.k8s.io/pause:3.10 }
---
apiVersion: v1
kind: Pod
metadata: { name: quebrado }
spec:
  containers:
    - name: app
      image: $IMG_BUSYBOX
      command: [sh, -c, "echo iniciando; cat /config/app.conf"]
YAML
kubectl -n depura wait --for=condition=Ready pod/minimo --timeout=120s
