#!/usr/bin/env bash
# Monta o cenário do mock exam g2a e marca a hora de início.
# GERADO por cursos/simulados.py a partir de cka/simulados/banco.py. Não edite: mude o banco e gere de novo.
set -euo pipefail
P=g2a
. "$(dirname "$0")/../../ambiente/lib.sh"
. "$(dirname "$0")/../comum.sh"

limpar() {
  m_devolve   # control plane quebrado pela prova: volta antes de tudo, senão nada mais apaga
  # T01
  no "$CP" rm -f /etc/kubernetes/kube-scheduler.yaml.desligado
  # T03
  kubectl delete clusterrolebinding g2a-inspetor-nos --ignore-not-found >/dev/null 2>&1 || true
  kubectl delete clusterrole g2a-ver-nos --ignore-not-found >/dev/null 2>&1 || true
  # T07
  kubectl delete csr g2a-bia g2a-temporario --ignore-not-found >/dev/null 2>&1 || true
  # T08
  for pv in $(kubectl get pv -o jsonpath='{range .items[?(@.spec.storageClassName=="g2a-rapido")]}{.metadata.name}{"\n"}{end}' 2>/dev/null); do
    kubectl delete pv "$pv" --wait=false >/dev/null 2>&1 || true
  done
  kubectl delete sc g2a-rapido --ignore-not-found >/dev/null 2>&1 || true
  kubectl delete namespace g2a-agenda g2a-relatorio g2a-inspecao g2a-dados g2a-app-config g2a-cotacao g2a-projetos g2a-rapido-sc --ignore-not-found --wait=true --timeout=240s >/dev/null 2>&1 || true
  no "$CP" rm -rf "$OPTM" "$BKP"; no "$W1" rm -rf "$OPTM" "$BKP"; no "$W2" rm -rf "$OPTM" "$BKP"
  rm -rf "$D"
}
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$D"
for n in "$CP" "$W1" "$W2"; do no "$n" mkdir -p "$OPTM" "$BKP"; done
command -v openssl >/dev/null 2>&1 || { echo "Esta prova precisa do openssl instalado."; exit 1; }
for n in g2a-agenda g2a-relatorio g2a-inspecao g2a-dados g2a-app-config g2a-cotacao g2a-projetos g2a-rapido-sc; do kubectl create namespace $n; done

# T02 — Deployment relatorio com as réplicas prontas
kubectl -n g2a-relatorio create configmap relatorio-conf --from-literal=REGIAO=sul
cat <<YAML | kubectl -n g2a-relatorio apply -f - >/dev/null
apiVersion: apps/v1
kind: Deployment
metadata: { name: relatorio }
spec:
  replicas: 2
  selector: { matchLabels: { app: relatorio } }
  template:
    metadata: { labels: { app: relatorio } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: relatorio
          image: $IMG_BUSYBOX
          command: [sleep, "360000"]
          env:
            - name: REGIAO
              valueFrom: { configMapKeyRef: { name: relatorio-config, key: REGIAO } }
YAML

# T03 — A ServiceAccount inspetor lê recursos do cluster inteiro
kubectl -n g2a-inspecao create serviceaccount inspetor

# T04 — NetworkPolicy negar-tudo em g2a-dados
cria_app_eco g2a-dados api 1
cria_app_eco g2a-dados db 1
m_pod_sleep g2a-dados cliente

# T06 — O pod cliente recebe a resposta do Service cotacao
cria_app_eco g2a-cotacao cotacao 2
kubectl -n g2a-cotacao patch svc cotacao --type=json -p='[{"op":"replace","path":"/spec/ports/0/targetPort","value":8080}]'
m_pod_sleep g2a-cotacao cliente

# T07 — Pedido de certificado aprovado e usuário com acesso de leitura
openssl genrsa -out "$D/bia.key" 2048 2>/dev/null
openssl req -new -key "$D/bia.key" -subj "/CN=bia/O=devs" -out "$D/bia.csr"
cat <<YAML | kubectl apply -f - >/dev/null
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata: { name: g2a-bia }
spec:
  request: $(base64 < "$D/bia.csr" | tr -d '\n')
  signerName: kubernetes.io/kube-apiserver-client
  usages: [client auth]
YAML

# Espera o que foi criado ficar de pé antes de ligar o relógio (o que nasce quebrado não fica Ready: segue adiante).
for n in g2a-agenda g2a-relatorio g2a-inspecao g2a-dados g2a-app-config g2a-cotacao g2a-projetos g2a-rapido-sc; do kubectl -n $n wait --for=condition=Ready pod --all --timeout=60s >/dev/null 2>&1 & done; wait

# T01 — O kube-scheduler volta e o pod agendado sai de Pending (por último: mexe no cluster)
m_guarda kube-scheduler.yaml
no "$CP" sh -c "sed -i 's#--kubeconfig=\\(.*\\)/scheduler\\.conf#--kubeconfig=\\1/scheduler-novo.conf#' $MAN/kube-scheduler.yaml"
espera 180 m_fora kube-scheduler
m_pod_sleep g2a-agenda agendado
sleep 3

date +%s > "$D/.inicio"
