#!/usr/bin/env bash
# Solução comentada do simulado. Cada bloco é uma tarefa; a ordem é a de quem quer pontuar rápido.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=prova

# T01 — ClusterRole existente + RoleBinding: as permissões valem só no namespace do binding.
kubectl -n $ns create serviceaccount auditor
kubectl -n $ns create rolebinding auditor-view --clusterrole=view --serviceaccount=$ns:auditor

# T02 — três comandos imperativos.
kubectl -n $ns create deployment web --image=nginx:1.27-alpine --replicas=3
kubectl -n $ns set resources deploy/web --requests=cpu=50m,memory=32Mi
kubectl -n $ns label deploy web tier=front

# T03 — NodePort fixo precisa de YAML (ou de um patch depois do expose).
kubectl -n $ns expose deploy web --name=web-np --type=NodePort --port=80
kubectl -n $ns patch svc web-np --type=json -p='[{"op":"replace","path":"/spec/ports/0/nodePort","value":30090}]'

# T04 — nodeName fura o scheduler; nodeSelector por hostname também serviria.
kubectl -n $ns run fixo --image=busybox:1.37 --overrides="{\"spec\":{\"nodeName\":\"$W2\"}}" --command -- sleep 360000

# T05 — ConfigMap como volume: uma chave vira um arquivo.
kubectl -n $ns create configmap parametros --from-literal=LIMITE=10
cat <<'YAML' | kubectl -n $ns apply -f -
apiVersion: v1
kind: Pod
metadata:
  name: leitor
spec:
  terminationGracePeriodSeconds: 2
  containers:
    - name: leitor
      image: busybox:1.37
      command: ["sleep", "360000"]
      volumeMounts:
        - { name: parametros, mountPath: /etc/parametros }
  volumes:
    - name: parametros
      configMap: { name: parametros }
YAML

# T06 — PV e PVC com a mesma classe e modo de acesso.
cat <<'YAML' | kubectl apply -f -
apiVersion: v1
kind: PersistentVolume
metadata:
  name: pv-prova
spec:
  capacity: { storage: 100Mi }
  accessModes: [ReadWriteOnce]
  storageClassName: prova
  hostPath: { path: /mnt/prova }
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: pvc-prova
  namespace: prova
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: prova
  resources:
    requests: { storage: 50Mi }
YAML

# T07 — a política fica no namespace do DESTINO (prova-db). Seleciona tudo e libera só a origem pedida.
cat <<'YAML' | kubectl apply -f -
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: so-prova
  namespace: prova-db
spec:
  podSelector: {}
  policyTypes: [Ingress]
  ingress:
    - from:
        - namespaceSelector:
            matchLabels: { kubernetes.io/metadata.name: prova }
          podSelector:
            matchLabels: { acesso: banco }
      ports:
        - { protocol: TCP, port: 80 }
YAML

# T08 — dois defeitos: tag inexistente e request de 500Gi de memória (nenhum nó comporta).
kubectl -n $ns set image deploy/quebrado app=busybox:1.37
kubectl -n $ns set resources deploy/quebrado --requests=memory=16Mi

# T09 — log filtrado.
kubectl -n $ns logs registrador | grep ERRO > "$home/92/erros.txt"

# T10 — static pod: arquivo na pasta de manifestos do nó do control plane.
kubectl run sentinela --image=busybox:1.37 --dry-run=client -o yaml --command -- sleep 360000 |
  no "$CP" sh -c 'cat > /etc/kubernetes/manifests/sentinela.yaml'

# T11 — HPA imperativo (o Deployment já tem request de CPU, da T02).
cat <<'YAML' | kubectl -n $ns apply -f -
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: web
spec:
  scaleTargetRef: { apiVersion: apps/v1, kind: Deployment, name: web }
  minReplicas: 3
  maxReplicas: 5
  metrics:
    - type: Resource
      resource: { name: cpu, target: { type: Utilization, averageUtilization: 70 } }
YAML

# T12 — Service ClusterIP + HTTPRoute ligada ao Gateway que já existe.
kubectl -n $ns expose deploy web --port=80
cat <<'YAML' | kubectl -n $ns apply -f -
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: prova-rota
spec:
  parentRefs:
    - name: prova-gw
  hostnames: ["prova.exemplo.local"]
  rules:
    - backendRefs:
        - { name: web, port: 80 }
YAML

# T13 — snapshot do etcd, com os caminhos lidos do manifesto.
no "$CP" sh -c '
  M=/etc/kubernetes/manifests/etcd.yaml
  flag() { grep -- "--$1=" $M | head -1 | cut -d= -f2; }
  ETCDCTL_API=3 etcdctl --endpoints=https://127.0.0.1:2379 \
    --cacert=$(flag trusted-ca-file) --cert=$(flag cert-file) --key=$(flag key-file) \
    snapshot save /opt/prova/etcd.db'

# Espera tudo assentar antes de corrigir.
kubectl -n $ns rollout status deploy/web --timeout=180s
kubectl -n $ns rollout status deploy/quebrado --timeout=180s
kubectl -n $ns wait --for=condition=Ready pod/fixo pod/leitor --timeout=180s
espera 90 sh -c "kubectl -n $ns get pvc pvc-prova -o jsonpath='{.status.phase}' | grep -q Bound"
espera 90 sh -c "kubectl get pod sentinela-$CP -o jsonpath='{.status.phase}' | grep -q Running"
sleep 8
