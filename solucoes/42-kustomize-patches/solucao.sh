#!/usr/bin/env bash
# Solução comentada do lab 42.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
o="$home/42/overlays/homolog"

# Um arquivo só. Transformadores cuidam do que vale para todos os recursos; patches, do que é específico.
cat > "$o/kustomization.yaml" <<'YAML'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
  - ../../base
namespace: homolog
nameSuffix: -hml
commonAnnotations:
  time: plataforma
# Troca a tag sem patch. O name é o nome da imagem como está na base, sem tag.
images:
  - name: nginx
    newTag: 1.28-alpine
patches:
  # Patch JSON 6902: operações com caminho exato. Bom para REMOVER e para mexer em um item de lista.
  # O target aponta para o nome da BASE (api), não para o nome final (api-hml).
  - target: { kind: Deployment, name: api }
    patch: |-
      - op: remove
        path: /spec/template/spec/containers/0/env/0
  # Patch de mesclagem estratégica: um pedaço do objeto. A lista containers é mesclada pelo campo name,
  # então declarar só o container log ACRESCENTA, sem apagar o api.
  - patch: |-
      apiVersion: apps/v1
      kind: Deployment
      metadata:
        name: api
      spec:
        template:
          spec:
            containers:
              - name: log
                image: busybox:1.37
                command: [sleep, "360000"]
YAML

# Sempre renderize antes de aplicar: erro de recuo aparece aqui.
kubectl kustomize "$o" | grep -E "name:|image:|DEBUG|REGIAO"
kubectl apply -k "$o"
kubectl -n homolog rollout status deploy/api-hml --timeout=180s
