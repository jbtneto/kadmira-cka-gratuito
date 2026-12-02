#!/usr/bin/env bash
# Entrega uma base pronta. O aluno escreve só o overlay.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns producao; rm -rf "$home/40"; }
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/40/base" "$home/40/overlays/producao"
cat > "$home/40/base/deployment.yaml" <<YAML
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
spec:
  replicas: 1
  selector:
    matchLabels: { app: web }
  template:
    metadata:
      labels: { app: web }
    spec:
      containers:
        - name: web
          image: $IMG_NGINX
          ports:
            - containerPort: 80
          envFrom:
            - configMapRef: { name: app-config }
YAML
cat > "$home/40/base/service.yaml" <<'YAML'
apiVersion: v1
kind: Service
metadata:
  name: web
spec:
  selector: { app: web }
  ports:
    - port: 80
      targetPort: 80
YAML
cat > "$home/40/base/kustomization.yaml" <<'YAML'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
  - deployment.yaml
  - service.yaml
configMapGenerator:
  - name: app-config
    literals:
      - MODO=desenvolvimento
      - COR=azul
YAML
( cd "$home/40/base" && cksum deployment.yaml service.yaml kustomization.yaml ) > "$home/40/.base.cksum"
kubectl create namespace producao
