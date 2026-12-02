#!/usr/bin/env bash
# Solução comentada do lab 46.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=config

cat <<YAML | kubectl -n $ns apply -f -
# 1) command substitui o ENTRYPOINT da imagem; args substitui o CMD.
#    \$(AMBIENTE) é expandido pelo Kubernetes com o valor da variável do container. Não precisa de shell.
apiVersion: v1
kind: Pod
metadata: { name: eco }
spec:
  restartPolicy: Never
  containers:
    - name: eco
      image: $IMG_BUSYBOX
      command: [echo]
      args: ["ambiente:", "\$(AMBIENTE)"]
      env:
        - { name: AMBIENTE, value: producao }
---
# 3) fieldRef lê campos do próprio pod (downward API).
apiVersion: v1
kind: Pod
metadata: { name: infos }
spec:
  containers:
    - name: infos
      image: $IMG_BUSYBOX
      command: [sleep, "360000"]
      env:
        - name: "NO"
          valueFrom: { fieldRef: { fieldPath: spec.nodeName } }
        - name: MEU_IP
          valueFrom: { fieldRef: { fieldPath: status.podIP } }
YAML

# 2) O evento diz: exec: "sleeep": executable file not found. Erro de digitação no comando.
kubectl -n $ns describe pod -l app=relogio | grep -m1 -i "not found" || true
kubectl -n $ns patch deployment relogio --type=json -p='[{"op":"replace","path":"/spec/template/spec/containers/0/command","value":["sleep","360000"]}]'
kubectl -n $ns rollout status deploy/relogio --timeout=120s
kubectl -n $ns wait --for=condition=Ready pod/infos --timeout=120s
espera 60 sh -c "kubectl -n $ns logs eco | grep -q producao"
kubectl -n $ns logs eco
