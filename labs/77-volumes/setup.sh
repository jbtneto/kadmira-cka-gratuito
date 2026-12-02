#!/usr/bin/env bash
# Um pod que monta um ConfigMap inexistente: fica em ContainerCreating.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns oficina; }
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace oficina
cat <<YAML | kubectl -n oficina apply -f -
apiVersion: v1
kind: Pod
metadata: { name: projetado }
spec:
  terminationGracePeriodSeconds: 2
  containers:
    - name: app
      image: $IMG_BUSYBOX
      command: ["sleep", "360000"]
      volumeMounts: [{ name: tema, mountPath: /etc/tema }]
  volumes:
    - { name: tema, configMap: { name: tema } }
YAML
espera 60 sh -c "kubectl -n oficina describe pod projetado | grep -q FailedMount"
