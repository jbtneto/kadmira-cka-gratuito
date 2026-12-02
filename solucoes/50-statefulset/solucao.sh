#!/usr/bin/env bash
# Solução comentada do lab 50.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=banco

# 1) Headless = clusterIP None. O DNS passa a devolver os IPs dos pods e cria um nome para cada pod.
kubectl -n $ns create service clusterip db --clusterip=None --tcp=80:80

# 2) StatefulSet: serviceName liga ao Service headless; volumeClaimTemplates cria um PVC por pod.
cat <<'YAML' | kubectl -n $ns apply -f -
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: db
spec:
  serviceName: db
  replicas: 3
  selector:
    matchLabels: { app: db }
  template:
    metadata:
      labels: { app: db }
    spec:
      terminationGracePeriodSeconds: 2
      containers:
        - name: nginx
          image: nginx:1.27-alpine
          ports: [{ containerPort: 80 }]
          volumeMounts:
            - { name: dados, mountPath: /usr/share/nginx/html }
  volumeClaimTemplates:
    - metadata:
        name: dados
      spec:
        accessModes: [ReadWriteOnce]
        resources:
          requests:
            storage: 50Mi
YAML
#    Os pods nascem em ordem: db-0, depois db-1, depois db-2. Cada um espera o anterior ficar pronto.
kubectl -n $ns rollout status statefulset/db --timeout=300s

# 3) Nome estável: <pod>.<service>.<namespace>.svc.cluster.local
kubectl -n $ns run dns-sts --rm -i --restart=Never --quiet --image=busybox:1.37 -- \
  nslookup db-1.db.banco.svc.cluster.local > "$home/50/db-1.txt"
cat "$home/50/db-1.txt"

# 4) Reduzir remove do maior índice para o menor. O PVC fica: os dados esperam o pod voltar.
kubectl -n $ns scale statefulset db --replicas=2
espera 60 sh -c "! kubectl -n $ns get pod db-2"
kubectl -n $ns get pods,pvc
