#!/usr/bin/env bash
# Solução comentada do lab 79.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=cofre

# 1) Descobrir o provisionador da classe existente e criar a nova. Os campos ficam na raiz (não há spec).
antiga="$(kubectl get sc -o jsonpath='{range .items[?(@.metadata.annotations.storageclass\.kubernetes\.io/is-default-class=="true")]}{.metadata.name}{end}')"
prov="$(kubectl get sc "$antiga" -o jsonpath='{.provisioner}')"
cat <<YAML | kubectl apply -f -
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: rapido
provisioner: $prov
reclaimPolicy: Retain
volumeBindingMode: WaitForFirstConsumer
allowVolumeExpansion: true
YAML

# 2) Classe padrão é só uma anotação. Tire da antiga e ponha na nova.
kubectl annotate sc "$antiga" storageclass.kubernetes.io/is-default-class=false --overwrite
kubectl annotate sc rapido storageclass.kubernetes.io/is-default-class=true --overwrite

# 3) PVC sem storageClassName: o cluster preenche com a classe padrão no momento da criação.
cat <<'YAML' | kubectl -n $ns apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: cofre-dados
spec:
  accessModes: [ReadWriteOnce]
  resources:
    requests:
      storage: 200Mi
---
apiVersion: v1
kind: Pod
metadata:
  name: cofre
spec:
  terminationGracePeriodSeconds: 2
  containers:
    - name: cofre
      image: busybox:1.37
      command: ["sleep", "360000"]
      volumeMounts:
        - { name: dados, mountPath: /cofre }
  volumes:
    - name: dados
      persistentVolumeClaim: { claimName: cofre-dados }
YAML
kubectl -n $ns wait --for=condition=Ready pod/cofre --timeout=180s

# 4) O PV nasceu sozinho, com a política da classe.
kubectl -n $ns get pvc cofre-dados -o jsonpath='{.spec.volumeName}' > "$home/79/pv.txt"
kubectl get pv "$(cat "$home/79/pv.txt")"
