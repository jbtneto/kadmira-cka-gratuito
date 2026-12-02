#!/usr/bin/env bash
# Deixa um static pod "intruso" no segundo worker. O aluno cria o "vigia" no primeiro.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() {
  no "$W1" rm -f /etc/kubernetes/manifests/vigia.yaml
  no "$W2" rm -f /etc/kubernetes/manifests/intruso.yaml
  rm -rf "$home/19"
  espera 60 sh -c "! kubectl get pod intruso-$W2 vigia-$W1 2>/dev/null | grep -q ."
}
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/19"
no "$W1" mkdir -p /etc/kubernetes/manifests
no "$W2" mkdir -p /etc/kubernetes/manifests
cat <<YAML | no "$W2" sh -c 'cat > /etc/kubernetes/manifests/intruso.yaml'
apiVersion: v1
kind: Pod
metadata:
  name: intruso
  labels: { origem: desconhecida }
spec:
  containers:
    - name: intruso
      image: $IMG_BUSYBOX
      command: ["sleep", "360000"]
YAML
espera 90 kubectl get pod "intruso-$W2"
