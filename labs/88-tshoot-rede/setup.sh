#!/usr/bin/env bash
# Três defeitos: kube-proxy sem nó para rodar, Service com targetPort de nome errado e uma política que bloqueia a saída do cliente.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() {
  kubectl -n kube-system patch ds kube-proxy --type=merge \
    -p '{"spec":{"template":{"spec":{"nodeSelector":{"kubernetes.io/os":"linux","manutencao":null}}}}}' >/dev/null 2>&1 || true
  kubectl -n kube-system rollout status ds/kube-proxy --timeout=180s >/dev/null 2>&1 || true
  limpa_ns malha
}
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace malha
# kube-proxy sai de todos os nós ANTES de o Service existir: nenhuma regra é criada para ele.
kubectl -n kube-system patch ds kube-proxy --type=merge -p '{"spec":{"template":{"spec":{"nodeSelector":{"manutencao":"concluida"}}}}}'
espera 90 sh -c "[ \"\$(kubectl -n kube-system get pods -l k8s-app=kube-proxy --no-headers 2>/dev/null | wc -l | tr -d ' ')\" = 0 ]"
cat <<YAML | kubectl -n malha apply -f -
apiVersion: apps/v1
kind: Deployment
metadata: { name: painel }
spec:
  replicas: 2
  selector: { matchLabels: { app: painel } }
  template:
    metadata: { labels: { app: painel } }
    spec:
      terminationGracePeriodSeconds: 2
      containers:
        - name: nginx
          image: $IMG_NGINX
          ports: [{ name: http, containerPort: 80 }]
---
apiVersion: v1
kind: Service
metadata: { name: painel }
spec:
  selector: { app: painel }
  ports: [{ port: 80, targetPort: web }]
---
apiVersion: v1
kind: Pod
metadata: { name: cliente, labels: { app: cliente } }
spec:
  terminationGracePeriodSeconds: 2
  containers:
    - name: cliente
      image: $IMG_BUSYBOX
      command: ["sleep", "360000"]
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: manutencao-cliente }
spec:
  podSelector: { matchLabels: { app: cliente } }
  policyTypes: [Egress]
YAML
kubectl -n malha rollout status deploy/painel --timeout=120s
kubectl -n malha wait --for=condition=Ready pod/cliente --timeout=120s
