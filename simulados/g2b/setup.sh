#!/usr/bin/env bash
# Monta o cenário do mock exam g2b e marca a hora de início.
# GERADO por cursos/simulados.py a partir de cka/simulados/banco.py. Não edite: mude o banco e gere de novo.
set -euo pipefail
P=g2b
. "$(dirname "$0")/../../ambiente/lib.sh"
. "$(dirname "$0")/../comum.sh"

limpar() {
  # T08
  kubectl -n kube-system patch svc kube-dns --type=merge -p '{"spec":{"selector":{"k8s-app":"kube-dns"}}}' >/dev/null 2>&1 || true
  if [ -s "$home/.mock-$P-coredns" ]; then
    kubectl -n kube-system scale deploy coredns --replicas="$(cat "$home/.mock-$P-coredns")" >/dev/null 2>&1 || true
    kubectl -n kube-system rollout status deploy/coredns --timeout=180s >/dev/null 2>&1 || true
    rm -f "$home/.mock-$P-coredns"
  fi
  kubectl delete namespace g2b-portal-gw g2b-lote g2b-calculo g2b-painel-dns g2b-cache-mem g2b-prod g2b-nomes --ignore-not-found --wait=true --timeout=240s >/dev/null 2>&1 || true
  no "$CP" rm -rf "$OPTM" "$BKP"; no "$W1" rm -rf "$OPTM" "$BKP"; no "$W2" rm -rf "$OPTM" "$BKP"
  rm -rf "$D"
}
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$D"
for n in "$CP" "$W1" "$W2"; do no "$n" mkdir -p "$OPTM" "$BKP"; done
garante_traefik
for n in g2b-portal-gw g2b-lote g2b-calculo g2b-painel-dns g2b-cache-mem g2b-prod g2b-nomes; do kubectl create namespace $n; done

# T01 — Gateway portal-gw e HTTPRoute portal-rota entregando o host
cria_app_eco g2b-portal-gw portal 1

# T02 — Arquivos motivo.txt e codigo.txt do container que morre
kubectl -n g2b-lote run importador --image="$IMG_BUSYBOX" --overrides='{"spec":{"terminationGracePeriodSeconds":1}}' --command -- sh -c 'echo "iniciando lote 7731"; sleep 2; echo "falha: arquivo /dados/entrada-7731.csv ausente"; exit 3'
espera 120 sh -c "[ \"\$(kubectl -n g2b-lote get pod importador -o jsonpath='{.status.containerStatuses[0].restartCount}')\" -ge 1 ]" 

# T04 — HPA calculo com requests de CPU no Deployment
cat <<YAML | kubectl -n g2b-calculo apply -f - >/dev/null
apiVersion: apps/v1
kind: Deployment
metadata: { name: calculo }
spec:
  replicas: 1
  selector: { matchLabels: { app: calculo } }
  template:
    metadata: { labels: { app: calculo } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: calculo
          image: $IMG_BUSYBOX
          command: [sleep, "360000"]
YAML

# T05 — Arquivo dns.txt com a consulta ao nome do Service
cria_app_eco g2b-painel-dns painel 1

# T07 — Overlay do Kustomize aplicado no namespace g2b-prod
mkdir -p "$D/kustomize/base"
cat > "$D/kustomize/base/deployment.yaml" <<YAML
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api
spec:
  replicas: 1
  selector:
    matchLabels: { app: api }
  template:
    metadata:
      labels: { app: api }
    spec:
      terminationGracePeriodSeconds: 2
      containers:
        - name: api
          image: $IMG_NGINX
          ports:
            - containerPort: 80
YAML
cat > "$D/kustomize/base/service.yaml" <<'YAML'
apiVersion: v1
kind: Service
metadata:
  name: api
spec:
  selector: { app: api }
  ports:
    - port: 80
      targetPort: 80
YAML
cat > "$D/kustomize/base/kustomization.yaml" <<'YAML'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
  - deployment.yaml
  - service.yaml
YAML

# T08 — Os pods voltam a resolver nomes de Service
cria_app_eco g2b-nomes web 1
m_pod_sleep g2b-nomes cliente

# Espera o que foi criado ficar de pé antes de ligar o relógio (o que nasce quebrado não fica Ready: segue adiante).
for n in g2b-portal-gw g2b-lote g2b-calculo g2b-painel-dns g2b-cache-mem g2b-prod g2b-nomes; do kubectl -n $n wait --for=condition=Ready pod --all --timeout=60s >/dev/null 2>&1 & done; wait

# T08 — Os pods voltam a resolver nomes de Service (por último: mexe no cluster)
kubectl -n kube-system get deploy coredns -o jsonpath='{.spec.replicas}' > "$home/.mock-$P-coredns"
kubectl -n kube-system scale deploy coredns --replicas=0
sleep 5

date +%s > "$D/.inicio"
