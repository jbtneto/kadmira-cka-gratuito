#!/usr/bin/env bash
# Solução comentada do lab 77.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=oficina

cat <<YAML | kubectl -n $ns apply -f -
# 1) emptyDir: nasce vazio com o pod e é visto por todos os containers que o montarem.
apiVersion: v1
kind: Pod
metadata:
  name: duo
spec:
  terminationGracePeriodSeconds: 2
  containers:
    - name: escritor
      image: busybox:1.37
      command: ["sh", "-c", "while true; do date > /dados/hora.txt; sleep 2; done"]
      volumeMounts:
        - { name: troca, mountPath: /dados }
    - name: leitor
      image: nginx:1.27-alpine
      volumeMounts:
        - { name: troca, mountPath: /usr/share/nginx/html, readOnly: true }
  volumes:
    - name: troca
      emptyDir: {}
---
# 2) medium: Memory usa a memória RAM (tmpfs) e conta no limite de memória do pod.
apiVersion: v1
kind: Pod
metadata:
  name: cache
spec:
  terminationGracePeriodSeconds: 2
  containers:
    - name: cache
      image: busybox:1.37
      command: ["sleep", "360000"]
      volumeMounts:
        - { name: cache, mountPath: /cache }
  volumes:
    - name: cache
      emptyDir: { medium: Memory, sizeLimit: 64Mi }
---
# 3) hostPath: um diretório do disco do nó. Sempre que der, somente leitura.
apiVersion: v1
kind: Pod
metadata:
  name: logs-no
spec:
  nodeName: $W1
  terminationGracePeriodSeconds: 2
  containers:
    - name: logs
      image: busybox:1.37
      command: ["sleep", "360000"]
      volumeMounts:
        - { name: logs, mountPath: /host-logs, readOnly: true }
  volumes:
    - name: logs
      hostPath: { path: /var/log, type: Directory }
YAML

# 4) FailedMount: configmap "tema" not found. O kubelet tenta de novo sozinho quando o ConfigMap aparece.
kubectl -n $ns describe pod projetado | grep -i failedmount | tail -1 || true
kubectl -n $ns create configmap tema --from-literal=cor=azul

kubectl -n $ns wait --for=condition=Ready pod/duo pod/cache pod/logs-no --timeout=180s
kubectl -n $ns wait --for=condition=Ready pod/projetado --timeout=240s
sleep 3
