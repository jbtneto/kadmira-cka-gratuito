#!/usr/bin/env bash
# Solução comentada do lab 93 (simulado 2).
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=prova2

# T01) Nó é recurso do cluster: ClusterRole + ClusterRoleBinding.
kubectl create clusterrole ver-nos --verb=get,list --resource=nodes
kubectl create clusterrolebinding inspetor-nos --clusterrole=ver-nos --serviceaccount=$ns:inspetor

# T02) Imagem e réplicas. O nome do container é o da imagem usada no create deployment: nginx.
kubectl -n $ns set image deploy/loja nginx=nginx:1.28-alpine
kubectl -n $ns scale deploy/loja --replicas=4

# T03) Dois containers, um volume. Cada container monta o mesmo emptyDir no caminho que precisa.
# T04) A classe é do cluster; o pod só cita o nome.
kubectl create priorityclass alta --value=50000
cat <<YAML | kubectl -n $ns apply -f -
apiVersion: v1
kind: Pod
metadata: { name: duplo }
spec:
  containers:
    - name: web
      image: $IMG_NGINX
      volumeMounts: [{ name: pagina, mountPath: /usr/share/nginx/html }]
    - name: leitor
      image: $IMG_BUSYBOX
      command: [sleep, "360000"]
      volumeMounts: [{ name: pagina, mountPath: /dados }]
  volumes:
    - { name: pagina, emptyDir: {} }
---
apiVersion: v1
kind: Pod
metadata: { name: urgente }
spec:
  priorityClassName: alta
  containers:
    - { name: urgente, image: $IMG_BUSYBOX, command: [sleep, "360000"] }
---
# T06) PV e PVC casam por classe, modo de acesso e tamanho (o PV precisa ser maior ou igual).
apiVersion: v1
kind: PersistentVolume
metadata: { name: pv-prova2 }
spec:
  capacity: { storage: 100Mi }
  accessModes: [ReadWriteOnce]
  storageClassName: prova2
  hostPath: { path: /mnt/prova2 }
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: dados }
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: prova2
  resources: { requests: { storage: 50Mi } }
---
apiVersion: v1
kind: Pod
metadata: { name: grava }
spec:
  containers:
    - name: grava
      image: $IMG_BUSYBOX
      command: [sleep, "360000"]
      volumeMounts: [{ name: dados, mountPath: /dados }]
  volumes:
    - name: dados
      persistentVolumeClaim: { claimName: dados }
---
# T07) Só entrada, só para app=api, só de papel=front, só na porta 80.
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: so-front }
spec:
  podSelector: { matchLabels: { app: api } }
  policyTypes: [Ingress]
  ingress:
    - from: [{ podSelector: { matchLabels: { papel: front } } }]
      ports: [{ protocol: TCP, port: 80 }]
YAML

# T05) cordon marca o nó como não agendável. drain também expulsaria os pods: não é o que se pede.
kubectl cordon "$W2"

# T08) Um contexto novo reaproveitando o cluster e o usuário do contexto atual.
atual="$(kubectl config current-context)"
cluster="$(kubectl config view -o jsonpath="{.contexts[?(@.name==\"$atual\")].context.cluster}")"
usuario="$(kubectl config view -o jsonpath="{.contexts[?(@.name==\"$atual\")].context.user}")"
kubectl config set-context prova2 --cluster="$cluster" --user="$usuario" --namespace=$ns

# T09) Primeiro defeito: Pending, FailedScheduling por nodeSelector que nenhum nó tem. Remove o seletor.
kubectl -n $ns describe pod -l app=fila | grep -m1 -i "didn't match" || true
kubectl -n $ns patch deploy fila --type=json -p='[{"op":"remove","path":"/spec/template/spec/nodeSelector"}]'
#      Segundo defeito, que só aparece depois do primeiro: o comando é slep. Conserte e confira de novo.
kubectl -n $ns patch deploy fila --type=json -p='[{"op":"replace","path":"/spec/template/spec/containers/0/command","value":["sleep","360000"]}]'

# T10) custom-columns sem cabeçalho.
kubectl get nodes -o custom-columns=NOME:.metadata.name,VERSAO:.status.nodeInfo.kubeletVersion --no-headers > "$home/93/nos.txt"

kubectl -n $ns rollout status deploy/loja --timeout=180s
kubectl -n $ns rollout status deploy/fila --timeout=180s
kubectl -n $ns wait --for=condition=Ready pod/duplo pod/urgente pod/grava --timeout=180s
sleep 8
