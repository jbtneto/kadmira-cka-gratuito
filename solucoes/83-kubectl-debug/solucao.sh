#!/usr/bin/env bash
# Solução comentada do lab 83.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=depura

# 1) Container efêmero: entra no pod que já está rodando, sem reiniciar nada.
#    --target faz ele compartilhar os processos do container app. Na prova você usaria -it e um shell;
#    aqui o script não é interativo, então o container fica vivo com um sleep.
kubectl -n $ns debug minimo --image="$IMG_BUSYBOX" --target=app -c investigador -- sleep 360000
espera 60 sh -c "kubectl -n $ns get pod minimo -o jsonpath='{.status.ephemeralContainerStatuses[0].state.running}' | grep -q startedAt"

# 2) De dentro do efêmero, o processo 1 é o do container alvo.
kubectl -n $ns exec minimo -c investigador -- ps
kubectl -n $ns exec minimo -c investigador -- sh -c "tr '\0' ' ' < /proc/1/cmdline" > "$home/83/processo.txt"
cat "$home/83/processo.txt"

# 3) O pod quebrado morre antes de qualquer exec. O log mostra o motivo imediato...
kubectl -n $ns logs quebrado || true
#    ...e a cópia com outro comando deixa o container de pé para investigar o ambiente (arquivos, variáveis).
kubectl -n $ns debug quebrado --copy-to=quebrado-debug --container=app -- sleep 360000
kubectl -n $ns wait --for=condition=Ready pod/quebrado-debug --timeout=120s
kubectl -n $ns exec quebrado-debug -c app -- ls /config || true
