#!/usr/bin/env bash
# Solução comentada do lab 84.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=pane

# front — ImagePullBackOff. Os eventos mostram a tag "alpnie": erro de digitação.
kubectl -n $ns set image deploy/front nginx=nginx:1.27-alpine
kubectl -n $ns rollout status deploy/front --timeout=180s

# api — Pending. Evento: persistentvolumeclaim "api-dados" not found. Cria o PVC (classe padrão do cluster).
cat <<'YAML' | kubectl -n $ns apply -f -
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: api-dados
spec:
  accessModes: [ReadWriteOnce]
  resources:
    requests:
      storage: 100Mi
YAML
kubectl -n $ns rollout status deploy/api --timeout=180s

# fila — CrashLoopBackOff. O log diz: variavel de ambiente FILA_MODO obrigatoria.
kubectl -n $ns logs deploy/fila --tail=2 || true
kubectl -n $ns set env deploy/fila FILA_MODO=ativo
kubectl -n $ns rollout status deploy/fila --timeout=180s

# Service front — sem endpoints: o selector diz app=frontend, os pods têm app=front.
kubectl -n $ns patch svc front -p '{"spec":{"selector":{"app":"front"}}}'
sleep 3
kubectl -n $ns get endpointslices -l kubernetes.io/service-name=front
