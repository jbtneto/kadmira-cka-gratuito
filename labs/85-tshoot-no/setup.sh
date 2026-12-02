#!/usr/bin/env bash
# Primeiro worker: kubelet parado, desabilitado e com o caminho da CA errado no config.yaml.
# Segundo worker: cordon esquecido. Um Deployment que não cabe no control plane fica Pending.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
CFG=/var/lib/kubelet/config.yaml
limpar() {
  if no "$W1" test -f "$CFG.cka-original"; then
    no "$W1" sh -c "cp $CFG.cka-original $CFG && rm -f $CFG.cka-original"
  fi
  no "$W1" sh -c 'systemctl enable kubelet >/dev/null 2>&1; systemctl restart kubelet'
  kubectl uncordon "$W2" >/dev/null 2>&1 || true
  limpa_ns plantao
  espera 120 sh -c "kubectl get node $W1 --no-headers | grep -qw Ready"
}
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace plantao
kubectl cordon "$W2"
no "$W1" sh -c "cp $CFG $CFG.cka-original
  sed -i 's#^\(  *clientCAFile: .*\)\.crt#\1-antigo.crt#' $CFG
  systemctl disable kubelet >/dev/null 2>&1; systemctl stop kubelet"
cat <<YAML | kubectl -n plantao apply -f -
apiVersion: apps/v1
kind: Deployment
metadata: { name: ronda }
spec:
  replicas: 4
  selector: { matchLabels: { app: ronda } }
  template:
    metadata: { labels: { app: ronda } }
    spec:
      terminationGracePeriodSeconds: 2
      containers:
        - name: ronda
          image: $IMG_BUSYBOX
          command: ["sleep", "360000"]
YAML
# O nó leva cerca de 40 segundos para ser marcado como NotReady.
espera 120 sh -c "kubectl get node $W1 --no-headers | grep -q NotReady"
