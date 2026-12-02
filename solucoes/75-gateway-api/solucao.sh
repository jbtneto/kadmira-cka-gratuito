#!/usr/bin/env bash
# Solução comentada do lab 75.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=portal

# Leia o Ingress antes: ele é a especificação do que precisa ser recriado.
kubectl -n $ns get ingress portal -o yaml | grep -E 'host:|path:|name:|number:'
kubectl get gatewayclass

cat <<'YAML' | kubectl -n $ns apply -f -
# O Gateway é a "porta de entrada": classe (qual controlador), porta e protocolo.
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: portal-gw
spec:
  gatewayClassName: traefik
  listeners:
    - name: http
      protocol: HTTP
      port: 80
---
# A HTTPRoute é o roteamento: a que Gateway se liga, para quais hosts e para quais backends.
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: portal-rota
spec:
  parentRefs:
    - name: portal-gw
  hostnames:
    - portal.exemplo.local
  rules:
    - matches:
        - path: { type: PathPrefix, value: /blog }
      backendRefs:
        - { name: blog, port: 80 }
    - matches:
        - path: { type: PathPrefix, value: / }
      backendRefs:
        - { name: loja, port: 80 }
YAML

# Conferir as condições antes de desligar o caminho antigo.
kubectl -n $ns wait --for=condition=Programmed gateway/portal-gw --timeout=120s
kubectl -n $ns get httproute portal-rota -o jsonpath='{.status.parents[0].conditions[*].type}'; echo

# Só agora o Ingress sai.
kubectl -n $ns delete ingress portal
sleep 5
entrada portal.exemplo.local /
entrada portal.exemplo.local /blog
