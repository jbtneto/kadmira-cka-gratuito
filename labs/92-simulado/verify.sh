#!/usr/bin/env bash
# Corrige o simulado e calcula a nota (soma dos pesos das tarefas certas). Corte: 66%.
set -uo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=prova
nota=0; possivel=0
carrega_parte "$(dirname "$0")/lab.yaml"
# tarefa <id> <peso> <mensagem> <função>
tarefa() {
  na_parte "$1" || return 0   # PARTE=a|b: só as tarefas da parte
  possivel=$((possivel + $2))
  if "$4" >/dev/null 2>&1; then item "$1" true ""; nota=$((nota + $2)); else item "$1" false "$3"; falhou=1; fi
}
pode() { [ "$(kubectl auth can-i "$@" 2>/dev/null)" = yes ]; }
chega() { kubectl -n "$1" exec "$2" -- wget -q -T 3 -O- "$3" >/dev/null 2>&1; }

t01() {
  local sa=system:serviceaccount:$ns:auditor
  kubectl -n $ns get sa auditor && pode list pods -n $ns --as=$sa && pode list deployments -n $ns --as=$sa &&
    ! pode list pods -n default --as=$sa && ! pode delete pods -n $ns --as=$sa && ! pode list secrets -n $ns --as=$sa
}
t02() {
  igual "$(jp $ns deploy/web '{.status.readyReplicas}')" 3 && igual "$(jp $ns deploy/web '{.metadata.labels.tier}')" front &&
    jp $ns deploy/web '{.spec.template.spec.containers[0].image}' | grep -q '^nginx' &&
    igual "$(jp $ns deploy/web '{.spec.template.spec.containers[0].resources.requests.cpu}')" 50m &&
    igual "$(jp $ns deploy/web '{.spec.template.spec.containers[0].resources.requests.memory}')" 32Mi
}
t03() {
  igual "$(jp $ns svc/web-np '{.spec.type}')" NodePort && igual "$(jp $ns svc/web-np '{.spec.ports[0].nodePort}')" 30090 &&
    curl_no http://localhost:30090/ | grep -qi nginx
}
t04() { igual "$(jp $ns pod/fixo '{.status.phase}')" Running && igual "$(jp $ns pod/fixo '{.spec.nodeName}')" "$W2"; }
t05() {
  igual "$(jp $ns cm/parametros '{.data.LIMITE}')" 10 && igual "$(kubectl -n $ns exec leitor -- cat /etc/parametros/LIMITE 2>/dev/null)" 10
}
t06() {
  igual "$(kubectl get pv pv-prova -o jsonpath='{.spec.capacity.storage}')" 100Mi &&
    igual "$(kubectl get pv pv-prova -o jsonpath='{.spec.hostPath.path}')" /mnt/prova &&
    igual "$(jp $ns pvc/pvc-prova '{.status.phase}')" Bound && igual "$(jp $ns pvc/pvc-prova '{.spec.volumeName}')" pv-prova
}
t07() {
  local ip
  ip="$(jp prova-db svc/banco '{.spec.clusterIP}')"
  [ -n "$(kubectl -n prova-db get networkpolicy -o name)" ] && chega $ns com-acesso "http://$ip" && ! chega $ns sem-acesso "http://$ip"
}
t08() {
  igual "$(jp $ns deploy/quebrado '{.status.readyReplicas}')" 2 && igual "$(jp $ns deploy/quebrado '{.status.updatedReplicas}')" 2
}
t09() {
  local f="$home/92/erros.txt"
  [ -s "$f" ] && grep -q 'codigo=P17' "$f" && ! grep -v ERRO "$f" | grep -q .
}
t10() {
  igual "$(jp default "pod/sentinela-$CP" '{.status.phase}')" Running &&
    igual "$(jp default "pod/sentinela-$CP" '{.metadata.ownerReferences[0].kind}')" Node
}
t11() {
  igual "$(jp $ns hpa/web '{.spec.scaleTargetRef.name}')" web && igual "$(jp $ns hpa/web '{.spec.minReplicas}')" 3 &&
    igual "$(jp $ns hpa/web '{.spec.maxReplicas}')" 5 &&
    igual "$(jp $ns hpa/web '{.spec.metrics[0].resource.target.averageUtilization}')" 70
}
t12() {
  igual "$(jp $ns httproute/prova-rota '{.spec.parentRefs[0].name}')" prova-gw && entrada prova.exemplo.local / | grep -qi nginx
}
t13() { no "$CP" etcdutl snapshot status /opt/prova/etcd.db; }

tarefa t01 6 "A SA auditor precisa ler recursos em prova (via ClusterRole view) e não pode ler fora, apagar nem ver Secrets." t01
tarefa t02 7 "Deployment web: 3 réplicas prontas, imagem nginx, label tier=front no Deployment, requests cpu 50m e memória 32Mi." t02
tarefa t03 6 "Service web-np: NodePort 30090 respondendo com o nginx do web." t03
tarefa t04 6 "O pod fixo precisa estar Running no nó $W2." t04
tarefa t05 7 "ConfigMap parametros com LIMITE=10, montado em /etc/parametros no pod leitor." t05
tarefa t06 8 "PV pv-prova (100Mi, hostPath /mnt/prova) e PVC pvc-prova ligados um ao outro." t06
tarefa t07 9 "Em prova-db, só pods com acesso=banco do namespace prova devem chegar ao banco (testei com-acesso e sem-acesso)." t07
tarefa t08 8 "O Deployment quebrado precisa de 2 réplicas prontas." t08
tarefa t09 6 "~/cka/92/erros.txt precisa ter só as linhas de ERRO do pod registrador." t09
tarefa t10 8 "Não achei o static pod sentinela-$CP em Running." t10
tarefa t11 7 "HPA web: alvo Deployment web, mínimo 3, máximo 5, 70% de CPU." t11
tarefa t12 10 "A HTTPRoute prova-rota precisa estar ligada ao prova-gw e entregar prova.exemplo.local no Service web." t12
tarefa t13 12 "Não achei um snapshot válido do etcd em /opt/prova/etcd.db no nó $CP." t13

echo
if [ -f "$home/92/.inicio" ]; then
  echo "Tempo desde o início: $(( ($(date +%s) - $(cat "$home/92/.inicio")) / 60 )) minutos (limite sugerido: $(minutos_da_parte "$(dirname "$0")/lab.yaml" 90))."
fi
[ -n "$PARTE" ] && [ "$possivel" -gt 0 ] && nota=$((nota * 100 / possivel))   # nota da parte, sobre os pontos dela
echo "Nota: $nota%  (corte da CKA: 66%)${PARTE:+  [parte $PARTE]}"
if [ "$nota" -ge 66 ]; then echo "Aprovado no simulado."; else echo "Abaixo do corte. Refaça os labs dos domínios em que perdeu ponto."; fi
exit "$falhou"
