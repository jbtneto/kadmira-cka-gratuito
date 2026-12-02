#!/usr/bin/env bash
# Solução comentada do lab 43.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"

# 1) CRD é um recurso como outro qualquer. -o name facilita filtrar.
kubectl get crd -o name | grep 'cert-manager\.io$' > "$home/43/crds.txt"

# 2) kubectl explain funciona para CRDs: a documentação vem do schema OpenAPI do próprio CRD.
kubectl explain certificate.spec.subject > "$home/43/subject.txt"

# 3) e 4) Sem a documentação do site à mão, o caminho é explain + um YAML mínimo.
cat <<'YAML' | kubectl apply -f -
apiVersion: cert-manager.io/v1
kind: ClusterIssuer            # escopo de cluster: sem namespace
metadata:
  name: interno
spec:
  selfSigned: {}
---
apiVersion: cert-manager.io/v1
kind: Certificate
metadata:
  name: site-tls
  namespace: site
spec:
  secretName: site-tls         # onde o operador grava a chave e o certificado
  dnsNames:
    - site.exemplo.local
  issuerRef:
    name: interno
    kind: ClusterIssuer        # o padrão é Issuer (do namespace); aqui precisa dizer que é ClusterIssuer
YAML

# O operador reconcilia: Certificate -> CertificateRequest -> Secret.
kubectl -n site wait --for=condition=Ready certificate/site-tls --timeout=120s
kubectl -n site get certificate,certificaterequest,secret
