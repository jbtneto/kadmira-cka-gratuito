#!/usr/bin/env bash
# Solução comentada do lab 35.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"

cat <<YAML | kubectl -n restrito apply -f -
# 1) Usuário e grupo podem ficar no pod (valem para todos os containers) ou no container.
#    fsGroup só existe no pod: muda o grupo dos arquivos dos volumes e entra como grupo suplementar.
apiVersion: v1
kind: Pod
metadata: { name: sem-root }
spec:
  securityContext: { runAsUser: 1000, runAsGroup: 3000, fsGroup: 2000 }
  containers:
    - name: app
      image: $IMG_BUSYBOX
      command: [sleep, "360000"]
      volumeMounts: [{ name: dados, mountPath: /dados }]
  volumes:
    - { name: dados, emptyDir: {} }
---
# 2) Raiz somente leitura é do container. O que a aplicação precisa escrever vai para um volume.
apiVersion: v1
kind: Pod
metadata: { name: imutavel }
spec:
  containers:
    - name: app
      image: $IMG_BUSYBOX
      command: [sleep, "360000"]
      securityContext: { readOnlyRootFilesystem: true }
      volumeMounts: [{ name: tmp, mountPath: /tmp }]
  volumes:
    - { name: tmp, emptyDir: {} }
---
# 3) capabilities só existe no container. Primeiro tira tudo, depois devolve só o necessário.
apiVersion: v1
kind: Pod
metadata: { name: rede }
spec:
  containers:
    - name: app
      image: $IMG_BUSYBOX
      command: [sleep, "360000"]
      securityContext:
        allowPrivilegeEscalation: false
        capabilities: { drop: [ALL], add: [NET_ADMIN] }
YAML
kubectl -n restrito wait --for=condition=Ready pod --all --timeout=120s
kubectl -n restrito exec sem-root -- id
