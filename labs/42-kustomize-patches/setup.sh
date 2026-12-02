#!/usr/bin/env bash
# Entrega a base. O aluno escreve o overlay de homologação.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns homolog; rm -rf "$home/42"; }
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/42/base" "$home/42/overlays/homolog"
kubectl create namespace homolog
cat > "$home/42/base/deployment.yaml" <<YAML
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api
spec:
  replicas: 1
  selector:
    matchLabels: { app: api }
  template:
    metadata:
      labels: { app: api }
    spec:
      terminationGracePeriodSeconds: 2
      containers:
        - name: api
          image: $IMG_NGINX
          env:
            - { name: DEBUG, value: "true" }
            - { name: REGIAO, value: sul }
          ports:
            - containerPort: 80
YAML
cat > "$home/42/base/service.yaml" <<'YAML'
apiVersion: v1
kind: Service
metadata:
  name: api
spec:
  selector: { app: api }
  ports:
    - port: 80
      targetPort: 80
YAML
cat > "$home/42/base/kustomization.yaml" <<'YAML'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
  - deployment.yaml
  - service.yaml
YAML
