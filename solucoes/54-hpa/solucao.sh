#!/usr/bin/env bash
# Solução comentada do lab 54.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=pico

# 1) Sem request, o HPA não tem como calcular "porcentagem de CPU": a conta é uso / request.
kubectl -n $ns set resources deploy/calculo --requests=cpu=50m --limits=cpu=100m
kubectl -n $ns rollout status deploy/calculo --timeout=120s

# 2) e 4) HPA em YAML (autoscaling/v2), porque o behavior não existe no comando imperativo.
#    Imperativo, só para a parte básica: kubectl autoscale deploy calculo --min=2 --max=6 --cpu-percent=50
cat <<'YAML' | kubectl -n $ns apply -f -
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: calculo
spec:
  scaleTargetRef: { apiVersion: apps/v1, kind: Deployment, name: calculo }
  minReplicas: 2
  maxReplicas: 6
  metrics:
    - type: Resource
      resource:
        name: cpu
        target: { type: Utilization, averageUtilization: 50 }
  behavior:
    scaleDown:
      stabilizationWindowSeconds: 30
YAML

# 3) O uso é de 100m (o limite) para um request de 50m: 200%. O HPA sobe até o máximo.
espera 240 sh -c "[ \"\$(kubectl -n $ns get hpa calculo -o jsonpath='{.status.currentReplicas}')\" -gt 2 ] && kubectl -n $ns get hpa calculo -o jsonpath='{.status.currentMetrics[0].resource.current.averageUtilization}' | grep -q '[0-9]'"
kubectl -n $ns get hpa calculo
