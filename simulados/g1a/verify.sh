#!/usr/bin/env bash
# Corrige o mock exam g1a e calcula a nota (soma dos pesos das tarefas certas). Corte: 66%.
# GERADO por cursos/simulados.py a partir de cka/simulados/banco.py. Não edite: mude o banco e gere de novo.
set -uo pipefail
P=g1a
. "$(dirname "$0")/../../ambiente/lib.sh"
. "$(dirname "$0")/../comum.sh"

t01() {
m_prontas g1a-faturas faturas 2 &&
  m_tpl g1a-faturas faturas '.containers[0].image' | grep -q '^nginx:1\.27'
}
t02() {
local q="system:serviceaccount:g1a-deploys:deploy-bot"
m_pode "$q" get deployments.apps -n g1a-deploys &&
  m_pode "$q" list deployments.apps -n g1a-deploys &&
  m_pode "$q" update deployments.apps -n g1a-deploys &&
  m_pode "$q" patch deployments.apps -n g1a-deploys &&
  ! m_pode "$q" delete deployments.apps -n g1a-deploys &&
  ! m_pode "$q" get secrets -n g1a-deploys &&
  ! m_pode "$q" create pods -n g1a-deploys
}
t03() {
local ip; ip="$(m_ip g1a-api-interna api)"
kubectl -n g1a-api-interna get networkpolicy so-front &&
  m_chega g1a-api-interna frente "http://$ip" && ! m_chega g1a-api-interna outro "http://$ip"
}
t04() {
m_prontas g1a-loja-app loja 4 && igual "$(m_tpl g1a-loja-app loja '.containers[0].image')" nginx:1.28-alpine
}
t05() {
igual "$(m_le g1a-estoque cliente "http://$(m_ip g1a-estoque estoque)")" estoque
}
t06() {
igual "$(kubectl get pv g1a-pv-dados -o jsonpath='{.spec.hostPath.path}' 2>/dev/null)" /mnt/mock-g1a && igual "$(jp g1a-volume pvc/dados '{.status.phase}')" Bound &&
  igual "$(jp g1a-volume pvc/dados '{.spec.volumeName}')" g1a-pv-dados && kubectl -n g1a-volume exec grava -- sh -c 'touch /dados/ok && df /dados'
}
t07() {
no "$CP" etcdutl snapshot status $OPTM/etcd-backup.db
}
t08() {
[ -s "$D/erros.txt" ] && ! grep -v -E '^ERRO pedido [0-9]+ recusado: estoque$' "$D/erros.txt" | grep -q .
}

tarefa t01 12 "O Deployment faturas precisa de 2 réplicas prontas com uma imagem nginx:1.27 que exista." t01
tarefa t02 13 "No namespace g1a-deploys a identidade precisa exatamente do que foi pedido (testei com kubectl auth can-i --as, inclusive o que ela NÃO pode)." t02
tarefa t03 14 "Com a política so-front, o pod frente precisa chegar na api e o pod outro não." t03
tarefa t04 15 "O Deployment loja precisa de 4 réplicas prontas e atualizadas, com a imagem nginx:1.28-alpine." t04
tarefa t05 12 "O pod cliente (namespace g1a-estoque) precisa receber 'estoque' ao chamar o Service estoque na porta 80." t05
tarefa t06 10 "Esperava o PV g1a-pv-dados (hostPath /mnt/mock-g1a), o PVC dados ligado a ele e o pod grava conseguindo escrever em /dados." t06
tarefa t07 12 "Não achei um snapshot válido em /opt/mock/g1a/etcd-backup.db no nó $CP (testei com etcdutl snapshot status)." t07
tarefa t08 12 "erros.txt precisa ter as linhas com ERRO do container api do pod coletor, e nenhuma linha do outro container." t08
resultado 66 60
