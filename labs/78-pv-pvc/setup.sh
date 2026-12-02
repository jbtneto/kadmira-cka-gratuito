#!/usr/bin/env bash
# Um PV pequeno (pv-antigo) e um PVC que pede mais do que ele oferece, com outro modo de acesso.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() {
  limpa_ns arquivo
  kubectl delete pv pv-relatorios pv-antigo --ignore-not-found --wait=true >/dev/null 2>&1 || true
}
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace arquivo
cat <<'YAML' | kubectl apply -f -
apiVersion: v1
kind: PersistentVolume
metadata: { name: pv-antigo }
spec:
  capacity: { storage: 2Gi }
  accessModes: [ReadWriteOnce]
  storageClassName: manual
  persistentVolumeReclaimPolicy: Retain
  hostPath: { path: /mnt/dados/antigo }
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: pvc-antigo, namespace: arquivo }
spec:
  accessModes: [ReadWriteMany]
  storageClassName: manual
  volumeName: pv-antigo
  resources:
    requests: { storage: 5Gi }
YAML
