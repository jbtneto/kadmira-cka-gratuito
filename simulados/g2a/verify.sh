#!/usr/bin/env bash
# Corrige o mock exam g2a e calcula a nota (soma dos pesos das tarefas certas). Corte: 66%.
# GERADO por cursos/simulados.py a partir de cka/simulados/banco.py. Não edite: mude o banco e gere de novo.
set -uo pipefail
P=g2a
. "$(dirname "$0")/../../ambiente/lib.sh"
. "$(dirname "$0")/../comum.sh"

t01() {
m_de_pe kube-scheduler && igual "$(m_fase g2a-agenda agendado)" Running
}
t02() {
m_prontas g2a-relatorio relatorio 2 &&
  igual "$(kubectl -n g2a-relatorio exec "$(m_pod g2a-relatorio relatorio)" -- printenv REGIAO)" sul && igual "$(kubectl -n g2a-relatorio get configmap --no-headers | grep -c "^relatorio-")" 1
}
t03() {
local q="system:serviceaccount:g2a-inspecao:inspetor"
m_pode "$q" get nodes &&
  m_pode "$q" list nodes &&
  ! m_pode "$q" delete nodes &&
  ! m_pode "$q" list secrets -n g2a-inspecao &&
  ! m_pode "$q" list pods -n kube-system
}
t04() {
local ip; ip="$(m_ip g2a-dados api)"
kubectl -n g2a-dados get networkpolicy negar-tudo &&
  igual "$(jp g2a-dados networkpolicy/negar-tudo '{.spec.podSelector}')" '{}' && kubectl -n g2a-dados get networkpolicy db-da-api &&
  ! m_chega g2a-dados cliente "http://$ip" && ! m_chega g2a-dados cliente "http://$(m_ip g2a-dados db)" && m_chega g2a-dados deploy/api "http://$(m_ip g2a-dados db)" 
}
t05() {
igual "$(kubectl -n g2a-app-config exec app -- printenv MODO)" producao && igual "$(kubectl -n g2a-app-config exec app -- cat /etc/senha/SENHA)" mock-g2a &&
  igual "$(jp g2a-app-config pod/app '{.spec.containers[0].env[?(@.name=="MODO")].valueFrom.configMapKeyRef.name}')" app-config
}
t06() {
igual "$(m_le g2a-cotacao cliente "http://$(m_ip g2a-cotacao cotacao)")" cotacao
}
t07() {
igual "$(kubectl get csr g2a-bia -o jsonpath='{.status.conditions[?(@.type=="Approved")].status}')" True &&
  openssl x509 -in "$D/bia.crt" -noout -subject | grep -q 'CN *= *bia' &&
  m_pode bia list pods -n g2a-projetos && m_pode bia get pods -n g2a-projetos && ! m_pode bia delete pods -n g2a-projetos && ! m_pode bia list pods -n default
}
t08() {
igual "$(kubectl get sc g2a-rapido -o jsonpath='{.provisioner}' 2>/dev/null)" "$(kubectl get sc -o jsonpath='{range .items[?(@.metadata.annotations.storageclass\.kubernetes\.io/is-default-class=="true")]}{.provisioner}{"\n"}{end}' | head -1)" && igual "$(kubectl get sc g2a-rapido -o jsonpath='{.reclaimPolicy}')" Retain &&
  igual "$(kubectl get sc g2a-rapido -o jsonpath='{.volumeBindingMode}')" WaitForFirstConsumer && igual "$(jp g2a-rapido-sc pvc/dados '{.status.phase}')" Bound && igual "$(jp g2a-rapido-sc pvc/dados '{.spec.storageClassName}')" g2a-rapido &&
  igual "$(m_fase g2a-rapido-sc usa)" Running && igual "$(m_txt "$D/pv.txt")" "$(jp g2a-rapido-sc pvc/dados '{.spec.volumeName}')" 
}

tarefa t01 12 "O kube-scheduler precisa estar 1/1 Running e o pod agendado (namespace g2a-agenda) precisa sair de Pending." t01
tarefa t02 12 "O Deployment relatorio precisa de 2 réplicas prontas com REGIAO=sul vinda do ConfigMap relatorio-conf (sem criar outro ConfigMap)." t02
tarefa t03 13 "A ServiceAccount inspetor precisa das leituras pedidas no cluster inteiro e de nada mais (não pode apagar, nem ler Secrets ou pods de outros namespaces)." t03
tarefa t04 14 "Em g2a-dados: o pod cliente não pode chegar em api nem em db, e os pods da api precisam chegar no db." t04
tarefa t05 15 "O pod app precisa ter MODO=producao vindo do ConfigMap app-config e o arquivo /etc/senha/SENHA com o valor do Secret app-senha." t05
tarefa t06 12 "O pod cliente (namespace g2a-cotacao) precisa receber 'cotacao' ao chamar o Service cotacao na porta 80." t06
tarefa t07 12 "O CSR g2a-bia precisa estar aprovado, o certificado (CN=bia) gravado no arquivo pedido, e bia precisa de get e list em pods só em g2a-projetos." t07
tarefa t08 10 "Esperava a StorageClass g2a-rapido (provisionador da classe padrão, Retain, WaitForFirstConsumer), o PVC dados Bound por ela, o pod usa Running e pv.txt com o nome do PV." t08
resultado 66 60
