#!/usr/bin/env bash
# Solução comentada do mock exam g1a. Ordem: primeiro o que conserta o cluster, por último o que reinicia o kube-apiserver.
# GERADO por cursos/simulados.py a partir de cka/simulados/banco.py. Não edite: mude o banco e gere de novo.
set -euo pipefail
P=g1a
. "$(dirname "$0")/../../../ambiente/lib.sh"
. "$(dirname "$0")/../../../simulados/comum.sh"


# ---------- T01 (12%) Deployment faturas com as réplicas prontas
# O evento do pod diz o que houve: a imagem nginx:1.27-alpnie não existe. É erro de digitação na tag.
kubectl -n g1a-faturas describe pod -l app=faturas | grep -m2 -i -E "pull|image" || true
kubectl -n g1a-faturas set image deploy/faturas faturas=nginx:1.27-alpine
kubectl -n g1a-faturas rollout status deploy/faturas --timeout=240s

# ---------- T02 (13%) Permissões mínimas no namespace g1a-deploys
# Role diz o quê; RoleBinding diz quem. Os dois no namespace, porque a permissão vale só nele.
kubectl -n g1a-deploys create role gerencia-deploys --verb=get,list,update,patch --resource=deployments.apps
kubectl -n g1a-deploys create rolebinding gerencia-deploys --role=gerencia-deploys --serviceaccount=g1a-deploys:deploy-bot
kubectl -n g1a-deploys auth can-i --list --as=system:serviceaccount:g1a-deploys:deploy-bot | sed -n 1,8p

# ---------- T03 (14%) NetworkPolicy so-front em g1a-api-interna
# Só entrada, só para app=api, só de papel=front, só na porta 80.
cat <<'YAML' | kubectl -n g1a-api-interna apply -f -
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
sleep 6

# ---------- T04 (15%) Deployment loja atualizado e com 4 réplicas
kubectl -n g1a-loja-app set image deploy/loja loja=nginx:1.28-alpine
kubectl -n g1a-loja-app scale deploy/loja --replicas=4
kubectl -n g1a-loja-app rollout status deploy/loja --timeout=240s

# ---------- T05 (12%) O pod cliente recebe a resposta do Service estoque
# Service sem endpoints = seletor que não casa com nenhum pod. Compare os dois lados.
kubectl -n g1a-estoque get endpointslices -l kubernetes.io/service-name=estoque
kubectl -n g1a-estoque get svc estoque -o jsonpath='{.spec.selector}{"\n"}'; kubectl -n g1a-estoque get pods -l app=estoque --show-labels
kubectl -n g1a-estoque patch svc estoque -p '{"spec":{"selector":{"app":"estoque"}}}'

# ---------- T06 (10%) PV g1a-pv-dados, PVC dados e pod grava escrevendo no volume
cat <<'YAML' | kubectl -n g1a-volume apply -f -
apiVersion: v1
kind: PersistentVolume
metadata: { name: g1a-pv-dados }
spec:
  capacity: { storage: 200Mi }
  accessModes: [ReadWriteOnce]
  persistentVolumeReclaimPolicy: Retain
  storageClassName: manual-g1a
  hostPath: { path: /mnt/mock-g1a }
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: dados }
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: manual-g1a
  resources: { requests: { storage: 100Mi } }
---
apiVersion: v1
kind: Pod
metadata: { name: grava }
spec:
  terminationGracePeriodSeconds: 1
  containers:
    - name: grava
      image: busybox:1.37
      command: [sleep, "360000"]
      volumeMounts: [{ name: dados, mountPath: /dados }]
  volumes:
    - name: dados
      persistentVolumeClaim: { claimName: dados }
YAML
kubectl -n g1a-volume wait --for=condition=Ready pod/grava --timeout=180s

# ---------- T07 (12%) Snapshot do etcd gravado no nó do control plane
# Nada de decorar caminho: o manifesto do etcd diz onde estão a CA, o certificado e a chave.
no "$CP" sh -c "
  arg() { grep -- \"--\$1=\" $MAN/etcd.yaml | head -1 | cut -d= -f2; }
  ETCDCTL_API=3 etcdctl --endpoints=https://127.0.0.1:2379 \
    --cacert=\$(arg trusted-ca-file) --cert=\$(arg cert-file) --key=\$(arg key-file) snapshot save $OPTM/etcd-backup.db
  etcdutl snapshot status $OPTM/etcd-backup.db -w table" 

# ---------- T08 (12%) Arquivo erros.txt com as linhas de erro do container api
# Pod com mais de um container: -c escolhe de qual ler. Sem ele, o kubectl usa o container padrão.
kubectl -n g1a-coleta logs coletor -c api | grep ERRO > "$D/erros.txt"
tail -2 "$D/erros.txt" 

sleep 8
