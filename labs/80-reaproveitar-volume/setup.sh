#!/usr/bin/env bash
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
# Um PV com dados cujo PVC foi apagado (fica Released) e um PV temporário com política Retain.
limpar() {
  limpa_ns arquivo
  kubectl delete pv pv-relatorios pv-temp --ignore-not-found --wait=true >/dev/null 2>&1 || true
  no "$W1" rm -rf /tmp/cka-80 /tmp/cka-80-temp
}
limpar
[ "${1:-}" = limpar ] && exit 0
no "$W1" sh -c 'mkdir -p /tmp/cka-80 /tmp/cka-80-temp && chmod 777 /tmp/cka-80 && echo fechamento-2026 > /tmp/cka-80/relatorio.txt'
kubectl create namespace arquivo
for par in pv-relatorios:/tmp/cka-80 pv-temp:/tmp/cka-80-temp; do
cat <<YAML | kubectl apply -f -
apiVersion: v1
kind: PersistentVolume
metadata: { name: ${par%%:*} }
spec:
  capacity: { storage: 1Gi }
  accessModes: [ReadWriteOnce]
  persistentVolumeReclaimPolicy: Retain
  storageClassName: arquivo
  hostPath: { path: ${par##*:} }
  nodeAffinity:
    required:
      nodeSelectorTerms:
        - matchExpressions:
            - { key: kubernetes.io/hostname, operator: In, values: ["$W1"] }
YAML
done
cat <<'YAML' | kubectl -n arquivo apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: relatorios }
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: arquivo
  volumeName: pv-relatorios
  resources: { requests: { storage: 1Gi } }
YAML
espera 60 sh -c "[ \"\$(kubectl get pv pv-relatorios -o jsonpath='{.status.phase}')\" = Bound ]"
kubectl -n arquivo create configmap origem --from-literal=uid="$(kubectl get pv pv-relatorios -o jsonpath='{.metadata.uid}')"
kubectl -n arquivo delete pvc relatorios --wait=true
espera 60 sh -c "[ \"\$(kubectl get pv pv-relatorios -o jsonpath='{.status.phase}')\" = Released ]"
