#!/usr/bin/env bash
# Solução comentada do lab 47.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=cadastro

# 1) Criação imperativa. O Secret generic codifica em base64 sozinho.
kubectl -n $ns create configmap app-config --from-literal=APP_MODO=producao --from-literal=APP_COR=verde
kubectl -n $ns create secret generic db-credenciais --from-literal=usuario=app --from-literal=senha='S3nh4-Forte'

# 2) e 3) Um patch só, para gerar um rollout só: envFrom (ConfigMap inteiro), env com secretKeyRef e o volume.
#    Na prova, `kubectl edit deploy cadastro` é o caminho natural; o resultado é o mesmo YAML.
kubectl -n $ns patch deploy cadastro --type=strategic -p '
spec:
  template:
    spec:
      volumes:
        - name: cfg
          configMap: { name: app-config }
      containers:
        - name: app
          envFrom:
            - configMapRef: { name: app-config }
          env:
            - name: DB_SENHA
              valueFrom:
                secretKeyRef: { name: db-credenciais, key: senha }
          volumeMounts:
            - { name: cfg, mountPath: /etc/app }
'
kubectl -n $ns rollout status deploy/cadastro --timeout=120s

# 4) O pod pede a chave URL; o ConfigMap tem a chave url. Chave de ConfigMap diferencia maiúscula de minúscula.
#    Sem mexer no Deployment: acrescentar a chave que ele pede.
kubectl -n $ns describe pod -l app=fila | grep -A2 -i 'warning' || true
kubectl -n $ns patch configmap fila-config -p '{"data":{"URL":"amqp://fila:5672"}}'
# O kubelet tenta de novo sozinho; não precisa apagar o pod.
kubectl -n $ns rollout status deploy/fila --timeout=180s
