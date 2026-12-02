#!/usr/bin/env bash
# Ajudantes dos mock exams. GERADO por cursos/simulados.py: não edite aqui.
# Carregado por setup.sh, verify.sh e solucao.sh de cada prova, depois de ambiente/lib.sh. Espera $P (id da prova).
D="$home/mock-$P"            # pasta de trabalho de quem faz a prova
OPTM="/opt/mock/$P"          # pasta de trabalho dentro dos nós
BKP="/opt/mock/.orig-$P"     # cópias dos arquivos originais dos nós, para a limpeza devolver
MAN=/etc/kubernetes/manifests
KCFG=/var/lib/kubelet/config.yaml
nota=0

# tarefa <id> <peso> <mensagem> <função>: soma o peso à nota se a função sair com 0.
tarefa() {
  if "$4" >/dev/null 2>&1; then item "$1" true ""; nota=$((nota + $2)); else item "$1" false "$3"; falhou=1; fi
}

# resultado <corte> <minutos>: tempo, nota e veredito.
resultado() {
  echo
  if [ -f "$D/.inicio" ]; then
    echo "Tempo desde o início: $(( ($(date +%s) - $(cat "$D/.inicio")) / 60 )) minutos (limite: $2)."
  fi
  echo "Nota: $nota%  (corte: $1%)"
  if [ "$nota" -ge "$1" ]; then echo "Aprovado no mock exam."; else echo "Abaixo do corte. Veja as dicas das tarefas erradas e refaça os labs desses temas."; fi
  exit "$falhou"
}

# m_pode <sujeito> <verbo> <recurso> [-n ns]: kubectl auth can-i em nome de alguém.
m_pode() { local quem=$1; shift; [ "$(kubectl auth can-i "$@" --as="$quem" 2>/dev/null)" = yes ]; }
# m_ip <ns> <service>: ClusterIP. As correções usam o IP para não depender do DNS do cluster.
m_ip() { jp "$1" "svc/$2" '{.spec.clusterIP}'; }
# m_chega <ns> <pod> <url> / m_le <ns> <pod> <url>: o pod recebe resposta HTTP em até 3 s? / corpo da resposta.
m_chega() { kubectl -n "$1" exec "$2" -- wget -q -T 3 -O- "$3" >/dev/null 2>&1; }
m_le() { kubectl -n "$1" exec "$2" -- wget -q -T 3 -O- "$3" 2>/dev/null; }
# m_prontas <ns> <deployment> <n>: n réplicas prontas, todas da versão atual, e nenhuma sobrando.
m_prontas() {
  igual "$(jp "$1" "deploy/$2" '{.status.readyReplicas}')" "$3" && igual "$(jp "$1" "deploy/$2" '{.status.updatedReplicas}')" "$3" &&
    igual "$(jp "$1" "deploy/$2" '{.status.replicas}')" "$3"
}
# m_tpl <ns> <deployment> <caminho dentro de spec.template.spec>
m_tpl() { jp "$1" "deploy/$2" "{.spec.template.spec$3}"; }
# m_pod <ns> <valor do label app>: nome do pod Running mais novo.
m_pod() { kubectl -n "$1" get pods -l "app=$2" --field-selector=status.phase=Running --sort-by=.metadata.creationTimestamp -o jsonpath='{.items[-1:].metadata.name}' 2>/dev/null; }
# m_nos_dos_pods <ns> <valor do label app>: nós onde há pods da aplicação, sem contar os que estão sendo encerrados.
m_nos_dos_pods() {
  kubectl -n "$1" get pods -l "app=$2" -o custom-columns=N:.spec.nodeName,D:.metadata.deletionTimestamp --no-headers 2>/dev/null | awk '$2=="<none>"{print $1}' | sort -u
}
# m_fase <ns> <pod>
m_fase() { jp "$1" "pod/$2" '{.status.phase}'; }
# m_txt <arquivo>: conteúdo sem espaços nem quebras. m_linhas <arquivo>: linhas não vazias, ordenadas, numa linha só.
m_txt() { tr -d '[:space:]' < "$1" 2>/dev/null; }
m_linhas() { tr -d ' \r\t' < "$1" 2>/dev/null | grep -v '^$' | sort | tr '\n' ' '; }
# m_api: a API responde? m_de_pe <componente>: o static pod está 1/1 Running?
m_api() { kubectl --request-timeout=5s get --raw=/readyz; }
m_de_pe() { kubectl --request-timeout=5s -n kube-system get pods --no-headers 2>/dev/null | grep "^$1-" | grep -q '1/1 *Running'; }
# m_flag <componente> <nome>: valor de --nome no PROCESSO que roda no control plane (vazio se não existe).
m_flag() {
  no "$CP" sh -c "ps -eo args | grep -E '^$1 ' | head -1 | tr ' ' '\n' | grep -- '^--$2=' | head -1" 2>/dev/null | sed 's/^[^=]*=//'
}
# m_arg <manifesto> <nome>: valor de --nome no ARQUIVO do static pod (ex.: m_arg etcd trusted-ca-file).
m_arg() { no "$CP" sh -c "grep -- '--$2=' $MAN/$1.yaml | head -1" 2>/dev/null | sed 's/^[^=]*=//' | tr -d ' \r'; }
# m_no_pronto <nó>
m_no_pronto() { igual "$(kubectl get node "$1" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null)" True; }
# m_agendavel <nó>: sem cordon.
m_agendavel() { [ "$(kubectl get node "$1" -o jsonpath='{.spec.unschedulable}' 2>/dev/null)" != true ]; }
m_no_fora() { ! m_no_pronto "$1"; }
m_fora() { ! m_de_pe "$1"; }
m_api_fora() { ! m_api; }

# m_guarda <arquivo...>: guarda os manifestos originais do control plane fora da pasta de manifestos (uma vez).
m_guarda() {
  local f
  no "$CP" mkdir -p "$BKP"
  for f in "$@"; do no "$CP" sh -c "[ -f $BKP/$f ] || cp $MAN/$f $BKP/$f"; done
}
# m_devolve: devolve os manifestos guardados e espera o control plane inteiro.
m_devolve() {
  local c
  if no "$CP" sh -c "ls $BKP/*.yaml >/dev/null 2>&1"; then
    no "$CP" sh -c "cp $BKP/*.yaml $MAN/ && rm -f $BKP/*.yaml"
    sleep 20
  fi
  espera 300 m_api
  for c in kube-apiserver kube-controller-manager kube-scheduler; do espera 180 m_de_pe $c; done
}
# m_guarda_kubelet <nó> / m_devolve_kubelet <nó>: o mesmo para a configuração do kubelet de um nó.
m_guarda_kubelet() { no "$1" sh -c "mkdir -p $BKP && { [ -f $BKP/kubelet-config.yaml ] || cp $KCFG $BKP/kubelet-config.yaml; }"; }
m_devolve_kubelet() {
  if no "$1" test -f "$BKP/kubelet-config.yaml"; then
    no "$1" sh -c "cp $BKP/kubelet-config.yaml $KCFG && rm -f $BKP/kubelet-config.yaml"
  fi
  no "$1" sh -c 'systemctl start containerd >/dev/null 2>&1; systemctl enable kubelet >/dev/null 2>&1; systemctl restart kubelet'
  espera 180 m_no_pronto "$1"
}
# m_apiserver_arg <argumento completo>: acrescenta um argumento ao kube-apiserver, se ainda não houver um com o mesmo nome.
m_apiserver_arg() {
  local nome="${1%%=*}"
  no "$CP" sh -c "grep -q -- '$nome=' $MAN/kube-apiserver.yaml || sed -i 's#^    - kube-apiserver\$#    - kube-apiserver\n    - $1#' $MAN/kube-apiserver.yaml"
}
# m_apiserver_monta <nome> <caminho no nó> <File|DirectoryOrCreate> [ro]: monta um caminho do nó no pod do kube-apiserver.
m_apiserver_monta() {
  local nome=$1 caminho=$2 tipo=$3 leitura=""
  [ "${4:-}" = ro ] && leitura="\n      readOnly: true"
  no "$CP" sh -c "grep -q 'name: $nome\$' $MAN/kube-apiserver.yaml || {
    sed -i 's#^    volumeMounts:\$#    volumeMounts:\n    - mountPath: $caminho\n      name: $nome$leitura#' $MAN/kube-apiserver.yaml
    sed -i 's#^  volumes:\$#  volumes:\n  - hostPath:\n      path: $caminho\n      type: $tipo\n    name: $nome#' $MAN/kube-apiserver.yaml
  }"
}
# m_pod_sleep <ns> <nome> [labels]: pod busybox parado, para servir de cliente nos testes.
m_pod_sleep() {
  kubectl -n "$1" run "$2" --image="$IMG_BUSYBOX" ${3:+--labels="$3"} --overrides='{"spec":{"terminationGracePeriodSeconds":1}}' --command -- sleep 360000
}
# m_etcd_le <chave>: conteúdo bruto de uma chave do etcd (certificados lidos do manifesto).
m_etcd_le() {
  kubectl -n kube-system exec "etcd-$CP" -- etcdctl --endpoints=https://127.0.0.1:2379 \
    --cacert="$(m_arg etcd trusted-ca-file)" --cert="$(m_arg etcd cert-file)" --key="$(m_arg etcd key-file)" get "$1" 2>/dev/null
}
# m_dns <ns> <nome>: saída do nslookup feito de dentro de um pod. O pod roda até o fim e a saída é lida do log
# (com kubectl run --rm -i, um comando rápido às vezes termina antes de o terminal ser ligado e a saída se perde).
m_dns() {
  local pod="dns-$RANDOM$RANDOM" i=0
  kubectl -n "$1" run "$pod" --image="$IMG_BUSYBOX" --restart=Never --command -- nslookup "$2" >/dev/null 2>&1 || return 1
  while [ "$i" -lt 40 ]; do
    case "$(jp "$1" "pod/$pod" '{.status.phase}')" in Succeeded | Failed) break ;; esac
    sleep 1; i=$((i + 1))
  done
  kubectl -n "$1" logs "$pod" 2>/dev/null
  kubectl -n "$1" delete pod "$pod" --wait=false >/dev/null 2>&1
}
# m_porta_api: porta do kube-apiserver (6443 no kubeadm; outros instaladores usam outra).
m_porta_api() { local p; p="$(m_flag kube-apiserver secure-port)"; echo "${p:-6443}"; }
# m_api_anonima <caminho>: código HTTP de uma chamada SEM credencial à API, feita de dentro do control plane.
m_api_anonima() {
  local p; p="$(m_flag kube-apiserver secure-port)"
  no "$CP" curl -sk -o /dev/null -w '%{http_code}' -m 5 "https://localhost:${p:-6443}$1" 2>/dev/null
}
