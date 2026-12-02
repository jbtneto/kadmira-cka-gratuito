#!/usr/bin/env bash
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=lote
completo() { igual "$(jp $ns "job/$1" '{.status.conditions[?(@.type=="Complete")].status}')" True; }

job() {
  completo calculo && igual "$(jp $ns job/calculo '{.spec.completions}')" 3 && igual "$(jp $ns job/calculo '{.spec.parallelism}')" 2 &&
    igual "$(jp $ns job/calculo '{.spec.backoffLimit}')" 2 && igual "$(jp $ns job/calculo '{.status.succeeded}')" 3
}
checa job "O Job calculo precisa de completions 3, parallelism 2, backoffLimit 2 e estar concluído com 3 sucessos." job

cron() {
  igual "$(jp $ns cronjob/limpeza '{.spec.schedule}')" '*/5 * * * *' &&
    igual "$(jp $ns cronjob/limpeza '{.spec.concurrencyPolicy}')" Forbid &&
    igual "$(jp $ns cronjob/limpeza '{.spec.successfulJobsHistoryLimit}')" 2
}
checa cronjob "O CronJob limpeza precisa de schedule '*/5 * * * *', concurrencyPolicy Forbid e successfulJobsHistoryLimit 2." cron

manual() { completo limpeza-manual && jp $ns job/limpeza-manual '{.metadata.annotations}' | grep -q 'cronjob.kubernetes.io/instantiate'; }
checa manual "O Job limpeza-manual precisa ter sido criado a partir do CronJob (kubectl create job --from) e estar concluído." manual

checa importacao "O Job importacao precisa terminar com sucesso (condição Complete)." completo importacao

fim "Tarefas que terminam: Job para rodar uma vez, CronJob para rodar sempre."
