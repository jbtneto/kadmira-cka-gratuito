#!/usr/bin/env bash
# Solução comentada do lab 51.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=esteira

# 1) O init container roda até o fim ANTES do container principal. Os dois enxergam o mesmo emptyDir.
cat <<'YAML' | kubectl -n $ns apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: site
spec:
  initContainers:
    - name: preparo
      image: busybox:1.37
      command: ["sh", "-c", "echo 'pronto em '$(date) > /work/index.html"]
      volumeMounts:
        - { name: pagina, mountPath: /work }
  containers:
    - name: nginx
      image: nginx:1.27-alpine
      volumeMounts:
        - { name: pagina, mountPath: /usr/share/nginx/html }
  volumes:
    - name: pagina
      emptyDir: {}
YAML
kubectl -n $ns wait --for=condition=Ready pod/site --timeout=120s

# 2) Sidecar: mais um item na lista containers, montando o mesmo volume. tail -F segue o arquivo.
kubectl -n $ns patch deploy app --type=json -p='[{"op":"add","path":"/spec/template/spec/containers/-","value":
  {"name":"leitor","image":"busybox:1.37","command":["sh","-c","tail -n+1 -F /var/log/app/app.log"],
   "volumeMounts":[{"name":"logs","mountPath":"/var/log/app"}]}}]'
kubectl -n $ns rollout status deploy/app --timeout=120s
sleep 6
kubectl -n $ns logs deploy/app -c leitor --tail=3

# 3) O log do init container diz o que falta: o nome "banco" não resolve. Um Service com esse nome basta
#    (o nome DNS de um Service existe mesmo que ele ainda não tenha pods atrás).
kubectl -n $ns logs espera-banco -c aguarda --tail=2
kubectl -n $ns create service clusterip banco --tcp=5432:5432
kubectl -n $ns wait --for=condition=Ready pod/espera-banco --timeout=120s
