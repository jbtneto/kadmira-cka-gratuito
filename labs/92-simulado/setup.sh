#!/usr/bin/env bash
# Monta o cenário do simulado: dois namespaces, um Deployment com dois defeitos, um pod que gera log,
# o banco a proteger, um Gateway pronto e as ferramentas do etcd no nó do control plane.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() {
  limpa_ns prova prova-db
  kubectl delete pv pv-prova --ignore-not-found --wait=true >/dev/null 2>&1 || true
  no "$CP" rm -rf /opt/prova /etc/kubernetes/manifests/sentinela.yaml
  rm -rf "$home/92"
}
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$home/92"
garante_etcdctl
garante_traefik
no "$CP" mkdir -p /opt/prova
kubectl create namespace prova
kubectl create namespace prova-db
cria_app_eco prova-db banco 1
cat <<YAML | kubectl -n prova apply -f -
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata: { name: prova-gw }
spec:
  gatewayClassName: traefik
  listeners: [{ name: http, protocol: HTTP, port: 80 }]
---
apiVersion: apps/v1
kind: Deployment
metadata: { name: quebrado }
spec:
  replicas: 2
  selector: { matchLabels: { app: quebrado } }
  template:
    metadata: { labels: { app: quebrado } }
    spec:
      terminationGracePeriodSeconds: 2
      containers:
        - name: app
          image: busybox:1.37-inexistente
          command: ["sleep", "360000"]
          resources: { requests: { memory: 500Gi } }
---
apiVersion: v1
kind: Pod
metadata: { name: registrador }
spec:
  terminationGracePeriodSeconds: 2
  containers:
    - name: registrador
      image: $IMG_BUSYBOX
      command: ["sh", "-c", "i=0; while true; do i=\$((i+1)); echo INFO lote \$i ok; [ \$((i % 4)) -eq 0 ] && echo ERRO lote \$i falhou codigo=P17; sleep 1; done"]
---
apiVersion: v1
kind: Pod
metadata: { name: com-acesso, labels: { acesso: banco } }
spec:
  terminationGracePeriodSeconds: 2
  containers: [{ name: c, image: $IMG_BUSYBOX, command: ["sleep", "360000"] }]
---
apiVersion: v1
kind: Pod
metadata: { name: sem-acesso, labels: { acesso: nenhum } }
spec:
  terminationGracePeriodSeconds: 2
  containers: [{ name: c, image: $IMG_BUSYBOX, command: ["sleep", "360000"] }]
YAML
kubectl -n prova wait --for=condition=Ready pod/registrador pod/com-acesso pod/sem-acesso --timeout=180s
espera 60 sh -c "kubectl -n prova logs registrador | grep -q ERRO"
# Parte B sozinha (PARTE=b): as tarefas T11 e T12 usam o Deployment web, que na prova inteira nasce na T02.
if [ "$PARTE" = b ]; then
  kubectl -n prova create deployment web --image="$IMG_NGINX" --replicas=3
  kubectl -n prova rollout status deploy/web --timeout=180s
fi
date +%s > "$home/92/.inicio"
