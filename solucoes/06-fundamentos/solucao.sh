#!/usr/bin/env bash
# Solução comentada do lab 06.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"

# 1) Namespace também recebe label: é assim que NetworkPolicy e outras regras escolhem namespaces.
kubectl create namespace estudo
kubectl label namespace estudo fase=inicio

# 2) kubectl run só cria pod de um container. Para dois: gera o YAML e acrescenta o segundo item da lista.
cat <<'YAML' | kubectl apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: duplo
  namespace: estudo
spec:
  containers:
    - name: web
      image: nginx:1.27-alpine
    - name: aux
      image: busybox:1.37
      command: ["sleep", "360000"]
YAML
kubectl -n estudo wait --for=condition=Ready pod/duplo --timeout=120s

# 3) Seletor com vírgula = E. -o name devolve "pod/p2"; custom-columns devolve só o nome.
kubectl -n base get pods -l ambiente=prod,camada=back --no-headers -o custom-columns=:.metadata.name > "$home/06/prod-back.txt"

# 4) annotate e label aceitam seletor. Remover: o nome da chave seguido de um traço.
kubectl -n base annotate pods -l camada=front responsavel=time-a
kubectl -n base label pod p3 temporario-

# 5) Três erros no arquivo: apiVersion v2 (Pod é v1), "containers" fora de spec (falta indentação)
#    e "imagem" no lugar de "image". O kubectl acusa um de cada vez.
cat > "$home/06/pod.yaml" <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: consertado
  namespace: base
  labels:
    app: consertado
spec:
  containers:
    - name: app
      image: busybox:1.37
      command: ["sleep", "360000"]
YAML
kubectl apply -f "$home/06/pod.yaml"
kubectl -n base wait --for=condition=Ready pod/consertado --timeout=120s
