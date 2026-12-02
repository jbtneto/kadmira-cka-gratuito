#!/usr/bin/env bash
# Corrige o simulado 3 e calcula a nota (soma dos pesos das tarefas certas). Corte: 66%.
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=prova3
nota=0; possivel=0
carrega_parte "$(dirname "$0")/lab.yaml"
tarefa() {
  na_parte "$1" || return 0   # PARTE=a|b: só as tarefas da parte
  possivel=$((possivel + $2))
  if "$4" >/dev/null 2>&1; then item "$1" true ""; nota=$((nota + $2)); else item "$1" false "$3"; falhou=1; fi
}
chega() { kubectl -n "$1" exec "$2" -- wget -q -T 3 -O- "$3" >/dev/null 2>&1; }

t01() { igual "$(jp $ns job/relatorio '{.status.succeeded}')" 3 && igual "$(jp $ns job/relatorio '{.spec.parallelism}')" 1 && igual "$(jp $ns job/relatorio '{.spec.completions}')" 3; }
t02() { igual "$(jp $ns cronjob/limpeza '{.spec.schedule}')" '*/5 * * * *' && igual "$(jp $ns cronjob/limpeza '{.spec.successfulJobsHistoryLimit}')" 2; }
t03() {
  igual "$(jp $ns deploy/site '{.status.readyReplicas}')" 3 && igual "$(jp $ns deploy/site '{.status.updatedReplicas}')" 3 &&
    igual "$(jp $ns deploy/site '{.spec.template.spec.containers[0].image}')" "$IMG_NGINX"
}
t04() {
  igual "$(kubectl -n $ns exec seguro -- id -u 2>/dev/null)" 1001 && ! kubectl -n $ns exec seguro -- touch /x 2>/dev/null &&
    igual "$(jp $ns pod/seguro '{.spec.containers[0].securityContext.capabilities.drop}')" '["ALL"]'
}
t05() {
  igual "$(jp $ns secret/banco '{.data.usuario}' | base64 -d 2>/dev/null)" app &&
    igual "$(kubectl -n $ns exec cliente-db -- printenv DB_USUARIO 2>/dev/null)" app &&
    igual "$(kubectl -n $ns exec cliente-db -- printenv DB_SENHA 2>/dev/null)" "tr0que-me" &&
    igual "$(jp $ns pod/cliente-db '{.spec.containers[0].env[?(@.name=="DB_SENHA")].valueFrom.secretKeyRef.name}')" banco
}
t06() {
  igual "$(kubectl get node "$W1" -o jsonpath='{.metadata.labels.camada}')" dados && igual "$(jp $ns pod/cache '{.spec.nodeName}')" "$W1" &&
    igual "$(jp $ns pod/cache '{.status.phase}')" Running &&
    { igual "$(jp $ns pod/cache '{.spec.nodeSelector.camada}')" dados || jp $ns pod/cache '{.spec.affinity.nodeAffinity}' | grep -q '"key":"camada"'; }
}
t07() { igual "$(jp $ns svc/interno '{.spec.ports[0].port}')" 8080 && chega $ns sonda http://interno:8080; }
t08() {
  igual "$(kubectl get pv pv-prova3 -o jsonpath='{.metadata.uid}')" "$(jp $ns cm/origem '{.data.uid}')" &&
    igual "$(kubectl get pv pv-prova3 -o jsonpath='{.spec.claimRef.name}')" recuperado && igual "$(jp $ns pvc/recuperado '{.status.phase}')" Bound
}
t09() { kubectl get node "$W2" --no-headers | awk '{print $2}' | grep -qx Ready; }
t10() {
  local n; n="$(kubectl get nodes --no-headers | wc -l | tr -d ' ')"
  igual "$(jp $ns ds/coletor '{.status.numberReady}')" "$n" && igual "$(jp $ns ds/coletor '{.status.desiredNumberScheduled}')" "$n"
}

tarefa t01 8 "Job relatorio: completions 3, parallelism 1 e as 3 execuções concluídas." t01
tarefa t02 8 "CronJob limpeza: schedule '*/5 * * * *' e successfulJobsHistoryLimit 2." t02
tarefa t03 10 "Deployment site: 3 réplicas prontas na imagem nginx:1.27-alpine (a versão anterior)." t03
tarefa t04 10 "Pod seguro: uid 1001, raiz somente leitura e capabilities drop [ALL]." t04
tarefa t05 8 "Secret banco (usuario=app, senha=tr0que-me) e pod cliente-db com DB_USUARIO e DB_SENHA vindos dele por secretKeyRef." t05
tarefa t06 10 "O nó $W1 precisa do label camada=dados e o pod cache precisa rodar nele por nodeSelector ou nodeAffinity." t06
tarefa t07 10 "O Service interno precisa expor o site na porta 8080 (testei http://interno:8080 a partir do pod sonda)." t07
tarefa t08 12 "O PV pv-prova3 precisa ser o mesmo objeto do início, ligado ao PVC recuperado." t08
tarefa t09 12 "O nó $W2 precisa estar Ready." t09
tarefa t10 12 "O DaemonSet coletor precisa de um pod pronto em cada nó, inclusive no control plane." t10

echo
if [ -f "$home/94/.inicio" ]; then
  echo "Tempo desde o início: $(( ($(date +%s) - $(cat "$home/94/.inicio")) / 60 )) minutos (limite sugerido: $(minutos_da_parte "$(dirname "$0")/lab.yaml" 75))."
fi
[ -n "$PARTE" ] && [ "$possivel" -gt 0 ] && nota=$((nota * 100 / possivel))   # nota da parte, sobre os pontos dela
echo "Nota: $nota%  (corte da CKA: 66%)${PARTE:+  [parte $PARTE]}"
if [ "$nota" -ge 66 ]; then echo "Aprovado no simulado."; else echo "Abaixo do corte. Refaça os labs dos domínios em que perdeu ponto."; fi
exit "$falhou"
