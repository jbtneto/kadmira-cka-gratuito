#!/usr/bin/env bash
# Solução comentada do lab 71.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"

cat <<'YAML' | kubectl apply -f -
# 1) Negar por padrão: seleciona todos os pods do namespace e não lista nenhuma origem permitida.
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: negar-tudo, namespace: dados }
spec:
  podSelector: {}
  policyTypes: [Ingress]
---
# 2) Políticas se somam: esta abre uma exceção sobre a de cima.
#    namespaceSelector e podSelector no MESMO item da lista = E (pods api dentro de namespaces time=app).
#    Em itens separados seria OU (qualquer pod de time=app, ou pods papel=api do próprio namespace).
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: permitir-api, namespace: dados }
spec:
  podSelector:
    matchLabels: { app: db }
  policyTypes: [Ingress]
  ingress:
    - from:
        - namespaceSelector:
            matchLabels: { time: app }
          podSelector:
            matchLabels: { papel: api }
      ports:
        - { protocol: TCP, port: 80 }
---
# 3) Egress: quando um pod passa a ter política de saída, tudo o que não está listado é bloqueado, inclusive o DNS.
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: api-saida, namespace: app }
spec:
  podSelector:
    matchLabels: { papel: api }
  policyTypes: [Egress]
  egress:
    - to:
        - namespaceSelector:
            matchLabels: { kubernetes.io/metadata.name: dados }
      ports:
        - { protocol: TCP, port: 80 }
    - ports:
        - { protocol: UDP, port: 53 }
        - { protocol: TCP, port: 53 }
YAML
sleep 8
kubectl -n app exec api -- wget -qO- -T 3 http://db.dados
