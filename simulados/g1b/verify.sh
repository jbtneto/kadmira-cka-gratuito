#!/usr/bin/env bash
# Corrige o mock exam g1b e calcula a nota (soma dos pesos das tarefas certas). Corte: 66%.
# GERADO por cursos/simulados.py a partir de cka/simulados/banco.py. Não edite: mude o banco e gere de novo.
set -uo pipefail
P=g1b
. "$(dirname "$0")/../../ambiente/lib.sh"
. "$(dirname "$0")/../comum.sh"

t01() {
igual "$(jp g1b-painel-svc svc/painel-externo '{.spec.type}')" NodePort && igual "$(jp g1b-painel-svc svc/painel-externo '{.spec.ports[0].nodePort}')" 31000 &&
  igual "$(curl_no http://localhost:31000)" painel
}
t02() {
igual "$(m_fase default "vigia-g1b-$W1")" Running && igual "$(jp default "pod/vigia-g1b-$W1" '{.metadata.ownerReferences[0].kind}')" Node
}
t03() {
igual "$(kubectl get node "$W1" -o jsonpath='{.metadata.labels.disco}')" ssd && m_prontas g1b-banco banco 2 &&
  igual "$(m_nos_dos_pods g1b-banco banco)" "$W1" &&
  { igual "$(m_tpl g1b-banco banco .nodeSelector.disco)" ssd || [ -n "$(m_tpl g1b-banco banco .affinity.nodeAffinity)" ]; }
}
t04() {
igual "$(jp g1b-fechamento job/fechamento-manual '{.status.succeeded}')" 1 && igual "$(jp g1b-fechamento job/fechamento-manual '{.metadata.ownerReferences[0].name}')" fechamento
}
t05() {
igual "$(jp g1b-vendas ingress/vendas '{.spec.ingressClassName}')" traefik && igual "$(entrada vendas.g1b.exemplo.local /)" vendas && igual "$(entrada vendas.g1b.exemplo.local /pedido/7)" vendas
}
t06() {
igual "$(jp g1b-leitor pvc/acervo '{.spec.volumeName}')" g1b-pv-acervo && igual "$(jp g1b-leitor pvc/acervo '{.status.phase}')" Bound && igual "$(m_fase g1b-leitor leitor)" Running &&
  igual "$(kubectl get pv g1b-pv-acervo -o jsonpath='{.metadata.uid}')" "$(jp g1b-leitor cm/origem '{.data.uid}')" && igual "$(kubectl get pv g1b-pv-acervo -o jsonpath='{.spec.capacity.storage}')" 500Mi &&
  igual "$(kubectl get pv g1b-pv-acervo -o jsonpath='{.spec.accessModes[0]}')" ReadWriteOnce && kubectl -n g1b-leitor exec leitor -- sh -c 'df /acervo | grep -q /acervo'
}
t07() {
igual "$(kubectl config view -o jsonpath='{.contexts[?(@.name=="g1b-dev")].context.namespace}')" g1b-dev &&
  igual "$(kubectl config view -o jsonpath='{.contexts[?(@.name=="g1b-dev")].context.cluster}')" "$(kubectl config view --minify -o jsonpath='{.contexts[0].context.cluster}')" &&
  igual "$(kubectl config current-context)" "$(cat "$D/.contexto")" 
}
t08() {
m_no_pronto "$W2" && igual "$(no "$W2" systemctl is-active kubelet)" active && igual "$(no "$W2" systemctl is-enabled kubelet)" enabled &&
  m_prontas g1b-ronda ronda 2
}

tarefa t01 13 "Esperava em g1b-painel-svc o Service painel-externo como pedido, entregando nos pods do Deployment painel." t01
tarefa t02 13 "Não achei o static pod vigia-g1b-$W1 em Running. O manifesto precisa estar na pasta de static pods do nó, com metadata.name vigia-g1b." t02
tarefa t03 15 "O nó $W1 precisa do label disco=ssd e o Deployment banco (label app=banco) precisa de 2 réplicas prontas nele, por nodeSelector ou nodeAffinity." t03
tarefa t04 12 "O Job fechamento-manual precisa ter sido criado a partir do CronJob fechamento (kubectl create job --from) e concluído." t04
tarefa t05 13 "O Ingress vendas (classe traefik) precisa entregar vendas.g1b.exemplo.local, em qualquer caminho, na aplicação vendas." t05
tarefa t06 10 "O PVC acervo precisa estar Bound no PV g1b-pv-acervo (o mesmo do início, 500Mi, ReadWriteOnce) e o pod leitor Running com o volume em /acervo." t06
tarefa t07 12 "Não achei no kubeconfig o contexto g1b-dev com o namespace g1b-dev e o cluster atual, ou o contexto atual foi trocado." t07
tarefa t08 12 "O nó $W2 precisa estar Ready, com os serviços do nó ativos e habilitados no boot, e o Deployment ronda precisa das 2 réplicas prontas." t08
resultado 66 60
