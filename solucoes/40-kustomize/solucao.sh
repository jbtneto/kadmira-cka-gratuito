#!/usr/bin/env bash
# Solução comentada do lab 40.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ov="$home/40/overlays/producao"

cat > "$ov/kustomization.yaml" <<'YAML'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
  - ../../base            # o overlay aponta para a base; nunca o contrário
namespace: producao
namePrefix: prod-
labels:
  - pairs:
      ambiente: producao
    includeSelectors: false   # label só em metadata; mexer em selector de Deployment existente dá erro
replicas:
  - name: web                 # nome ANTES do prefixo
    count: 3
patches:
  - target: { kind: Deployment, name: web }
    patch: |-
      apiVersion: apps/v1
      kind: Deployment
      metadata:
        name: web
      spec:
        template:
          spec:
            containers:
              - name: web     # a lista de containers é casada pelo nome
                resources:
                  limits:
                    memory: 128Mi
configMapGenerator:
  - name: app-config
    behavior: merge           # junta com o gerador da base em vez de criar outro
    literals:
      - MODO=producao
YAML

# Sempre olhe o resultado antes de aplicar.
kubectl kustomize "$ov" | sed -n 1,40p
kubectl apply -k "$ov"
kubectl -n producao rollout status deploy/prod-web --timeout=120s
