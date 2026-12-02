#!/usr/bin/env bash
# Três pods de carga (um gasta CPU), um pod com dois containers e um pod que morre logo depois de avisar o motivo.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns observa; rm -rf "$home/82"; }
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/82"
garante_metrics_server
kubectl create namespace observa
for p in a b c; do
  cmd='sleep 360000'
  [ "$p" = b ] && cmd='while true; do :; done'
  cat <<YAML | kubectl -n observa apply -f -
apiVersion: v1
kind: Pod
metadata: { name: carga-$p, labels: { app: carga } }
spec:
  terminationGracePeriodSeconds: 2
  containers:
    - name: carga
      image: $IMG_BUSYBOX
      command: ["sh", "-c", "$cmd"]
      resources: { limits: { cpu: 200m } }
YAML
done
cat <<YAML | kubectl -n observa apply -f -
apiVersion: v1
kind: Pod
metadata: { name: duplo }
spec:
  terminationGracePeriodSeconds: 2
  containers:
    - name: app
      image: $IMG_BUSYBOX
      command: ["sh", "-c", "while true; do echo INFO app: pedido processado; sleep 2; done"]
    - name: auditoria
      image: $IMG_BUSYBOX
      command: ["sh", "-c", "i=0; while true; do i=\$((i+1)); echo INFO auditoria: registro \$i gravado; [ \$((i % 3)) -eq 0 ] && echo ERRO auditoria: codigo=E42 registro \$i rejeitado; sleep 1; done"]
---
apiVersion: v1
kind: Pod
metadata: { name: caiu }
spec:
  terminationGracePeriodSeconds: 2
  containers:
    - name: caiu
      image: $IMG_BUSYBOX
      command: ["sh", "-c", "echo iniciando; echo 'FATAL motivo: arquivo /config/app.yaml nao encontrado'; exit 1"]
YAML
kubectl -n observa wait --for=condition=Ready pod/duplo pod/carga-a pod/carga-b pod/carga-c --timeout=120s
espera 90 sh -c "[ \"\$(kubectl -n observa get pod caiu -o jsonpath='{.status.containerStatuses[0].restartCount}')\" -ge 1 ]"
# As métricas levam cerca de um minuto para aparecer.
espera 150 sh -c "kubectl -n observa top pods -l app=carga --no-headers | grep -q carga-b"
