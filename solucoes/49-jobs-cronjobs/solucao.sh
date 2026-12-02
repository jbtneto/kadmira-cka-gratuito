#!/usr/bin/env bash
# Solução comentada do lab 49.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=lote

# 1) O create job gera a base; completions, parallelism e backoffLimit entram no YAML.
cat <<'YAML' | kubectl -n $ns apply -f -
apiVersion: batch/v1
kind: Job
metadata:
  name: calculo
spec:
  completions: 3      # quantas execuções com sucesso
  parallelism: 2      # quantos pods ao mesmo tempo
  backoffLimit: 2     # quantas novas tentativas antes de marcar como falho
  template:
    spec:
      restartPolicy: Never      # Job não aceita Always
      containers:
        - name: calculo
          image: busybox:1.37
          command: ["sh", "-c", "echo ok"]
YAML

# 2) CronJob: o create resolve nome, imagem e agenda; os outros campos entram por patch (ou edit).
kubectl -n $ns create cronjob limpeza --image=busybox:1.37 --schedule='*/5 * * * *' -- date
kubectl -n $ns patch cronjob limpeza -p '{"spec":{"concurrencyPolicy":"Forbid","successfulJobsHistoryLimit":2}}'

# 3) Execução fora de hora: um Job criado a partir do template do CronJob.
kubectl -n $ns create job limpeza-manual --from=cronjob/limpeza

# 4) O log mostra "can't open '/dados/entrada.csv'". O template de um Job é imutável: exporta, apaga e recria.
kubectl -n $ns logs job/importacao --tail=3 || true
kubectl -n $ns delete job importacao
kubectl -n $ns create job importacao --image=busybox:1.37 -- sh -c 'echo importado'

kubectl -n $ns wait --for=condition=Complete job/calculo job/limpeza-manual job/importacao --timeout=180s
kubectl -n $ns get jobs,cronjobs
