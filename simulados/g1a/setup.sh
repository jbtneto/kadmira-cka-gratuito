#!/usr/bin/env bash
# Monta o cenário do mock exam g1a e marca a hora de início.
# GERADO por cursos/simulados.py a partir de cka/simulados/banco.py. Não edite: mude o banco e gere de novo.
set -euo pipefail
P=g1a
. "$(dirname "$0")/../../ambiente/lib.sh"
. "$(dirname "$0")/../comum.sh"

limpar() {
  # T06
  kubectl delete pv g1a-pv-dados --ignore-not-found --wait=false >/dev/null 2>&1 || true
  kubectl delete namespace g1a-faturas g1a-deploys g1a-api-interna g1a-loja-app g1a-estoque g1a-volume g1a-coleta --ignore-not-found --wait=true --timeout=240s >/dev/null 2>&1 || true
  no "$CP" rm -rf "$OPTM" "$BKP"; no "$W1" rm -rf "$OPTM" "$BKP"; no "$W2" rm -rf "$OPTM" "$BKP"
  rm -rf "$D"
}
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$D"
for n in "$CP" "$W1" "$W2"; do no "$n" mkdir -p "$OPTM" "$BKP"; done
garante_etcdctl
for n in g1a-faturas g1a-deploys g1a-api-interna g1a-loja-app g1a-estoque g1a-volume g1a-coleta; do kubectl create namespace $n; done

# T01 — Deployment faturas com as réplicas prontas
cat <<YAML | kubectl -n g1a-faturas apply -f - >/dev/null
apiVersion: apps/v1
kind: Deployment
metadata: { name: faturas }
spec:
  replicas: 2
  selector: { matchLabels: { app: faturas } }
  template:
    metadata: { labels: { app: faturas } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: faturas
          image: nginx:1.27-alpnie
YAML

# T02 — Permissões mínimas no namespace g1a-deploys
kubectl -n g1a-deploys create serviceaccount deploy-bot

# T03 — NetworkPolicy so-front em g1a-api-interna
cria_app_eco g1a-api-interna api 1
m_pod_sleep g1a-api-interna frente papel=front
m_pod_sleep g1a-api-interna outro papel=outro

# T04 — Deployment loja atualizado e com 4 réplicas
cat <<YAML | kubectl -n g1a-loja-app apply -f - >/dev/null
apiVersion: apps/v1
kind: Deployment
metadata: { name: loja }
spec:
  replicas: 2
  selector: { matchLabels: { app: loja } }
  template:
    metadata: { labels: { app: loja } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: loja
          image: $IMG_NGINX
YAML

# T05 — O pod cliente recebe a resposta do Service estoque
cria_app_eco g1a-estoque estoque 2
kubectl -n g1a-estoque patch svc estoque -p '{"spec":{"selector":{"app":"estoque-v2"}}}'
m_pod_sleep g1a-estoque cliente

# T08 — Arquivo erros.txt com as linhas de erro do container api
cat <<'YAML' | kubectl -n g1a-coleta apply -f -
apiVersion: v1
kind: Pod
metadata: { name: coletor }
spec:
  terminationGracePeriodSeconds: 1
  containers:
    - name: proxy
      image: busybox:1.37
      command: [sh, -c, 'while true; do echo "ERRO proxy: tempo esgotado"; sleep 2; done']
    - name: api
      image: busybox:1.37
      command: [sh, -c, 'i=0; while true; do i=$((i+1)); echo "INFO pedido $i aceito"; [ $((i % 3)) -eq 0 ] && echo "ERRO pedido $i recusado: estoque"; sleep 1; done']
YAML

# Espera o que foi criado ficar de pé antes de ligar o relógio (o que nasce quebrado não fica Ready: segue adiante).
for n in g1a-faturas g1a-deploys g1a-api-interna g1a-loja-app g1a-estoque g1a-volume g1a-coleta; do kubectl -n $n wait --for=condition=Ready pod --all --timeout=60s >/dev/null 2>&1 & done; wait

date +%s > "$D/.inicio"
