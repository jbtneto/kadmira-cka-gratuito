#!/usr/bin/env bash
# Solução comentada do lab 78.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=arquivo

cat <<'YAML' | kubectl apply -f -
# 1) PV: recurso de cluster. Retain = quando o PVC for apagado, os dados e o PV ficam (estado Released).
apiVersion: v1
kind: PersistentVolume
metadata:
  name: pv-relatorios
spec:
  capacity:
    storage: 1Gi
  accessModes: [ReadWriteOnce]
  storageClassName: manual
  persistentVolumeReclaimPolicy: Retain
  hostPath:
    path: /mnt/dados/relatorios
---
# 2) PVC: pede 500Mi e recebe o volume inteiro de 1Gi (o PV não é dividido).
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: pvc-relatorios
  namespace: arquivo
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: manual
  resources:
    requests:
      storage: 500Mi
---
# 3) O pod referencia o PVC pelo nome; nunca o PV.
apiVersion: v1
kind: Pod
metadata:
  name: gerador
  namespace: arquivo
spec:
  terminationGracePeriodSeconds: 2
  containers:
    - name: gerador
      image: busybox:1.37
      command: ["sh", "-c", "date > /dados/relatorio.txt; sleep 360000"]
      volumeMounts:
        - name: dados
          mountPath: /dados
  volumes:
    - name: dados
      persistentVolumeClaim:
        claimName: pvc-relatorios
YAML
kubectl -n $ns wait --for=condition=Ready pod/gerador --timeout=120s

# 4) O pvc-antigo pede 5Gi e ReadWriteMany; o pv-antigo oferece 2Gi e ReadWriteOnce. Nunca vão casar.
#    Tamanho só pode aumentar (e só com classe que permita) e accessModes é imutável: apagar e recriar.
kubectl -n $ns delete pvc pvc-antigo
cat <<'YAML' | kubectl apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: pvc-antigo
  namespace: arquivo
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: manual
  volumeName: pv-antigo
  resources:
    requests:
      storage: 2Gi
YAML
espera 60 sh -c "kubectl -n $ns get pvc pvc-antigo -o jsonpath='{.status.phase}' | grep -q Bound"
kubectl get pv; kubectl -n $ns get pvc
