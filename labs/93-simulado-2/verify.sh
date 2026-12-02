#!/usr/bin/env bash
# Corrige o simulado 2 e calcula a nota (soma dos pesos das tarefas certas). Corte: 66%.
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=prova2
nota=0; possivel=0
carrega_parte "$(dirname "$0")/lab.yaml"
tarefa() {
  na_parte "$1" || return 0   # PARTE=a|b: só as tarefas da parte
  possivel=$((possivel + $2))
  if "$4" >/dev/null 2>&1; then item "$1" true ""; nota=$((nota + $2)); else item "$1" false "$3"; falhou=1; fi
}
pode() { [ "$(kubectl auth can-i "$@" 2>/dev/null)" = yes ]; }
chega() { kubectl -n "$1" exec "$2" -- wget -q -T 3 -O- "$3" >/dev/null 2>&1; }

t01() { local sa=system:serviceaccount:$ns:inspetor; pode list nodes --as=$sa && pode get nodes --as=$sa && ! pode delete nodes --as=$sa && ! pode list secrets -n $ns --as=$sa; }
t02() {
  igual "$(jp $ns deploy/loja '{.status.readyReplicas}')" 4 && igual "$(jp $ns deploy/loja '{.status.updatedReplicas}')" 4 &&
    igual "$(jp $ns deploy/loja '{.spec.template.spec.containers[0].image}')" nginx:1.28-alpine
}
t03() {
  igual "$(jp $ns pod/duplo '{.spec.containers[*].name}' | tr ' ' '\n' | sort | tr '\n' ' ')" "leitor web " &&
    igual "$(jp $ns pod/duplo '{.status.phase}')" Running &&
    kubectl -n $ns exec duplo -c leitor -- sh -c 'echo prova > /dados/index.html' &&
    igual "$(kubectl -n $ns exec duplo -c web -- cat /usr/share/nginx/html/index.html 2>/dev/null)" prova
}
t04() {
  igual "$(kubectl get priorityclass alta -o jsonpath='{.value}' 2>/dev/null)" 50000 &&
    igual "$(jp $ns pod/urgente '{.spec.priority}')" 50000 && igual "$(jp $ns pod/urgente '{.status.phase}')" Running
}
t05() { igual "$(kubectl get node "$W2" -o jsonpath='{.spec.unschedulable}')" true; }
t06() {
  igual "$(kubectl get pv pv-prova2 -o jsonpath='{.spec.hostPath.path}' 2>/dev/null)" /mnt/prova2 &&
    igual "$(jp $ns pvc/dados '{.status.phase}')" Bound && igual "$(jp $ns pvc/dados '{.spec.volumeName}')" pv-prova2 &&
    kubectl -n $ns exec grava -- sh -c 'touch /dados/ok && df /dados'
}
t07() {
  local ip; ip="$(jp $ns svc/api '{.spec.clusterIP}')"
  kubectl -n $ns get networkpolicy so-front && chega $ns frente "http://$ip" && ! chega $ns outro "http://$ip"
}
t08() { igual "$(kubectl config view -o jsonpath='{.contexts[?(@.name=="prova2")].context.namespace}')" prova2; }
t09() { igual "$(jp $ns deploy/fila '{.status.readyReplicas}')" 2 && igual "$(jp $ns deploy/fila '{.status.updatedReplicas}')" 2; }
t10() {
  local f="$home/93/nos.txt" n v
  [ -s "$f" ] || return 1
  kubectl get nodes -o jsonpath='{range .items[*]}{.metadata.name} {.status.nodeInfo.kubeletVersion}{"\n"}{end}' | while read -r n v; do
    grep -E "^$n[[:space:]]+$v[[:space:]]*$" "$f" >/dev/null || exit 1
  done
}

tarefa t01 8 "A SA inspetor precisa de get e list em nodes no cluster inteiro, e nada além (não pode apagar nós nem ler Secrets)." t01
tarefa t02 10 "Deployment loja: imagem nginx:1.28-alpine e 4 réplicas prontas e atualizadas." t02
tarefa t03 10 "Pod duplo: containers web e leitor, Running, e o que o leitor escreve em /dados precisa aparecer no web em /usr/share/nginx/html." t03
tarefa t04 8 "PriorityClass alta com valor 50000 e pod urgente Running com essa prioridade." t04
tarefa t05 8 "O nó $W2 precisa estar marcado como não agendável (cordon)." t05
tarefa t06 12 "PV pv-prova2 (hostPath /mnt/prova2), PVC dados ligado a ele e pod grava conseguindo escrever em /dados." t06
tarefa t07 12 "Com a política so-front, o pod frente precisa chegar na api e o pod outro não." t07
tarefa t08 10 "Não achei no kubeconfig o contexto prova2 com namespace prova2." t08
tarefa t09 14 "O Deployment fila precisa de 2 réplicas prontas (há dois defeitos)." t09
tarefa t10 8 "~/cka/93/nos.txt precisa ter uma linha por nó com o nome e a versão do kubelet." t10

echo
if [ -f "$home/93/.inicio" ]; then
  echo "Tempo desde o início: $(( ($(date +%s) - $(cat "$home/93/.inicio")) / 60 )) minutos (limite sugerido: $(minutos_da_parte "$(dirname "$0")/lab.yaml" 75))."
fi
[ -n "$PARTE" ] && [ "$possivel" -gt 0 ] && nota=$((nota * 100 / possivel))   # nota da parte, sobre os pontos dela
echo "Nota: $nota%  (corte da CKA: 66%)${PARTE:+  [parte $PARTE]}"
if [ "$nota" -ge 66 ]; then echo "Aprovado no simulado."; else echo "Abaixo do corte. Refaça os labs dos domínios em que perdeu ponto."; fi
exit "$falhou"
