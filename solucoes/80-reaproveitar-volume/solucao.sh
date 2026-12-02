#!/usr/bin/env bash
# Solução comentada do lab 80.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=arquivo

# 1) Released: o PV ainda aponta para o PVC antigo (claimRef com o UID dele). Nenhum PVC novo casa.
kubectl get pv pv-relatorios -o jsonpath='{.status.phase} {.spec.claimRef.name} {.spec.claimRef.uid}{"\n"}'
#    Tirar o claimRef devolve o PV para Available. Os dados não são tocados.
kubectl patch pv pv-relatorios --type=json -p='[{"op":"remove","path":"/spec/claimRef"}]'
kubectl get pv pv-relatorios

#    PVC novo apontando para o volume pelo nome: volumeName garante que é este PV, e não outro compatível.
cat <<'YAML' | kubectl -n $ns apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: relatorios-novo }
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: arquivo
  volumeName: pv-relatorios
  resources: { requests: { storage: 1Gi } }
YAML
espera 60 sh -c "[ \"\$(kubectl -n $ns get pvc relatorios-novo -o jsonpath='{.status.phase}')\" = Bound ]"

# 2) O pod. O PV tem nodeAffinity, então o scheduler coloca o pod no nó onde os dados estão.
cat <<YAML | kubectl -n $ns apply -f -
apiVersion: v1
kind: Pod
metadata: { name: leitor }
spec:
  containers:
    - name: leitor
      image: $IMG_BUSYBOX
      command: [sleep, "360000"]
      volumeMounts: [{ name: dados, mountPath: /dados }]
  volumes:
    - name: dados
      persistentVolumeClaim: { claimName: relatorios-novo }
YAML
kubectl -n $ns wait --for=condition=Ready pod/leitor --timeout=120s
kubectl -n $ns exec leitor -- cat /dados/relatorio.txt

# 3) A política de retenção é o único campo de PV que se troca à vontade.
kubectl patch pv pv-temp -p '{"spec":{"persistentVolumeReclaimPolicy":"Delete"}}'
kubectl get pv
