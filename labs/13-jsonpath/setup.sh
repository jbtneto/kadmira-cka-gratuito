#!/usr/bin/env bash
# Um namespace com pods de imagens variadas, criados em momentos diferentes, e um que nunca sobe.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns inventario; rm -rf "$home/13"; }
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/13"
kubectl create namespace inventario
kubectl -n inventario run pioneiro --image="$IMG_BUSYBOX" --command -- sleep 360000
sleep 2
kubectl -n inventario create deployment vitrine --image="$IMG_NGINX" --replicas=2
kubectl -n inventario run auxiliar --image="$IMG_BUSYBOX" --command -- sleep 360000
kubectl -n inventario run fantasma --image=registry.invalid/nao-existe:1.0
cat <<YAML | kubectl -n inventario apply -f -
apiVersion: v1
kind: Pod
metadata: { name: misto }
spec:
  terminationGracePeriodSeconds: 2
  containers:
    - { name: web, image: $IMG_NGINX }
    - { name: aux, image: $IMG_BUSYBOX, command: ["sleep", "360000"] }
YAML
kubectl -n inventario rollout status deploy/vitrine --timeout=120s
kubectl -n inventario wait --for=condition=Ready pod/pioneiro pod/auxiliar pod/misto --timeout=120s
