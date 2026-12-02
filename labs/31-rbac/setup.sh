#!/usr/bin/env bash
# Cria o namespace e um coletor cujo RoleBinding aponta para a ServiceAccount do namespace errado.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() {
  limpa_ns financeiro
  kubectl delete clusterrole visualiza-nos --ignore-not-found >/dev/null
  kubectl delete clusterrolebinding ana-nos --ignore-not-found >/dev/null
}
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace financeiro
cat <<YAML | kubectl apply -f -
apiVersion: v1
kind: ServiceAccount
metadata: { name: coletor, namespace: financeiro }
---
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata: { name: le-config, namespace: financeiro }
rules:
  - apiGroups: [""]
    resources: ["configmaps"]
    verbs: ["get", "list"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata: { name: coletor-le-config, namespace: financeiro }
roleRef: { apiGroup: rbac.authorization.k8s.io, kind: Role, name: le-config }
subjects:
  - { kind: ServiceAccount, name: coletor, namespace: default }
---
apiVersion: apps/v1
kind: Deployment
metadata: { name: coletor, namespace: financeiro }
spec:
  replicas: 1
  selector: { matchLabels: { app: coletor } }
  template:
    metadata: { labels: { app: coletor } }
    spec:
      serviceAccountName: coletor
      containers:
        - name: coletor
          image: $IMG_BUSYBOX
          command:
            - sh
            - -c
            - |
              api=https://kubernetes.default.svc/api/v1/namespaces/financeiro/configmaps
              while true; do
                t=\$(cat /var/run/secrets/kubernetes.io/serviceaccount/token)
                if wget -q -O /dev/null --no-check-certificate --header "Authorization: Bearer \$t" "\$api"; then
                  echo "ok: listei os configmaps"
                else
                  echo "ERRO: a API recusou a listagem de configmaps (403)"
                fi
                sleep 5
              done
YAML
kubectl -n financeiro rollout status deploy/coletor --timeout=120s
