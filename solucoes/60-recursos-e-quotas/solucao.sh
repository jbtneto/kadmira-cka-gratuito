#!/usr/bin/env bash
# Solução comentada do lab 60.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=cota

# 1) "Insufficient cpu". Recursos de um pod já criado não se editam assim: exporta, ajusta e recria.
kubectl -n $ns get pod enorme -o yaml | sed 's/cpu: "64"/cpu: 100m/' > "$home/enorme.yaml"
kubectl replace --force -f "$home/enorme.yaml"
kubectl -n $ns wait --for=condition=Ready pod/enorme --timeout=120s
rm -f "$home/enorme.yaml"

# 2) LimitRange: valores que a admissão escreve no pod quando o container não declara os seus.
cat <<'YAML' | kubectl -n $ns apply -f -
apiVersion: v1
kind: LimitRange
metadata:
  name: padroes
spec:
  limits:
    - type: Container
      defaultRequest:
        cpu: 100m
        memory: 64Mi
      default:
        cpu: 200m
        memory: 128Mi
YAML

# 3) ResourceQuota: o total do namespace. Com quota de requests, pod sem request é recusado
#    (o LimitRange acima evita isso para os próximos).
kubectl -n $ns create quota teto --hard=pods=5,requests.cpu=1,requests.memory=1Gi

# 4) Não há pod com erro porque os pods nem chegam a existir: quem reclama é o ReplicaSet.
kubectl -n cota-cheia describe rs | grep -i 'exceeded quota' | tail -1 || true
kubectl -n cota-cheia describe quota limite
#    A quota permite 2 pods. Aumenta para 4; o ReplicaSet tenta de novo sozinho (pode levar alguns segundos).
kubectl -n cota-cheia patch quota limite -p '{"spec":{"hard":{"pods":"4"}}}'
kubectl -n cota-cheia rollout status deploy/lotado --timeout=300s

# 5) PriorityClass é recurso de cluster. O pod só referencia pelo nome.
kubectl create priorityclass critico --value=100000 --description="cargas que nao podem esperar"
kubectl -n $ns run pagamento --image=busybox:1.37 --overrides='{"spec":{"priorityClassName":"critico"}}' --command -- sleep 360000
kubectl -n $ns wait --for=condition=Ready pod/pagamento --timeout=120s
kubectl -n $ns describe quota teto
