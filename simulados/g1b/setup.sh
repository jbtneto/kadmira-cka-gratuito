#!/usr/bin/env bash
# Monta o cenário do mock exam g1b e marca a hora de início.
# GERADO por cursos/simulados.py a partir de cka/simulados/banco.py. Não edite: mude o banco e gere de novo.
set -euo pipefail
P=g1b
. "$(dirname "$0")/../../ambiente/lib.sh"
. "$(dirname "$0")/../comum.sh"

limpar() {
  # T02
  no "$W1" sh -c 'grep -l "name: vigia-g1b" /etc/kubernetes/manifests/*.yaml 2>/dev/null | xargs -r rm -f' >/dev/null 2>&1 || true
  # T03
  kubectl label node "$W1" disco- >/dev/null 2>&1 || true
  # T06
  kubectl delete pv g1b-pv-acervo --ignore-not-found --wait=false >/dev/null 2>&1 || true
  # T07
  kubectl config delete-context g1b-dev >/dev/null 2>&1 || true
  # T08
  m_devolve_kubelet "$W2"
  no "$W2" systemctl enable --now containerd >/dev/null 2>&1 || true
  kubectl uncordon "$W2" >/dev/null 2>&1 || true
  kubectl delete namespace g1b-painel-svc g1b-banco g1b-fechamento g1b-vendas g1b-leitor g1b-dev g1b-ronda --ignore-not-found --wait=true --timeout=240s >/dev/null 2>&1 || true
  no "$CP" rm -rf "$OPTM" "$BKP"; no "$W1" rm -rf "$OPTM" "$BKP"; no "$W2" rm -rf "$OPTM" "$BKP"
  rm -rf "$D"
}
limpar
[ "${1:-}" = limpar ] && exit 0
mkdir -p "$D"
for n in "$CP" "$W1" "$W2"; do no "$n" mkdir -p "$OPTM" "$BKP"; done
garante_traefik
# O segundo worker fica reservado para a tarefa de nó: nada do resto da prova é agendado nele.
kubectl cordon "$W2"
for n in g1b-painel-svc g1b-banco g1b-fechamento g1b-vendas g1b-leitor g1b-dev g1b-ronda; do kubectl create namespace $n; done

# T01 — Service painel-externo expondo o Deployment painel
cria_app_eco g1b-painel-svc painel 2
kubectl -n g1b-painel-svc delete svc painel

# T02 — Static pod vigia-g1b rodando
no "$W1" mkdir -p /etc/kubernetes/manifests

# T04 — CronJob fechamento consertado e uma execução manual concluída
cat <<'YAML' | kubectl -n g1b-fechamento apply -f -
apiVersion: batch/v1
kind: CronJob
metadata: { name: fechamento }
spec:
  schedule: "17 3 * * *"
  jobTemplate:
    spec:
      backoffLimit: 1
      template:
        spec:
          restartPolicy: Never
          containers:
            - name: fechamento
              image: busybox:1.37
              command: [sh, -c, "ecoh fechamento ok"]
YAML

# T05 — Ingress vendas entregando o host na aplicação
cria_app_eco g1b-vendas vendas 1

# T06 — PVC acervo ligado ao PV e pod leitor rodando
cat <<'YAML' | kubectl -n g1b-leitor apply -f - >/dev/null
apiVersion: v1
kind: PersistentVolume
metadata: { name: g1b-pv-acervo }
spec:
  capacity: { storage: 500Mi }
  accessModes: [ReadWriteOnce]
  persistentVolumeReclaimPolicy: Retain
  storageClassName: acervo-g1b
  hostPath: { path: /tmp/mock-g1b-acervo }
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: acervo }
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: acervo
  resources: { requests: { storage: 200Mi } }
---
apiVersion: v1
kind: Pod
metadata: { name: leitor }
spec:
  terminationGracePeriodSeconds: 1
  containers:
    - name: leitor
      image: busybox:1.37
      command: [sleep, "360000"]
      volumeMounts: [{ name: dados, mountPath: /acervo }]
  volumes:
    - name: dados
      persistentVolumeClaim: { claimName: acervo }
YAML
kubectl -n g1b-leitor create configmap origem --from-literal=uid="$(kubectl get pv g1b-pv-acervo -o jsonpath='{.metadata.uid}')" 

# T07 — Contexto g1b-dev no kubeconfig
kubectl config current-context > "$D/.contexto"

# Espera o que foi criado ficar de pé antes de ligar o relógio (o que nasce quebrado não fica Ready: segue adiante).
for n in g1b-painel-svc g1b-banco g1b-fechamento g1b-vendas g1b-leitor g1b-dev g1b-ronda; do kubectl -n $n wait --for=condition=Ready pod --all --timeout=60s >/dev/null 2>&1 & done; wait
kubectl uncordon "$W2"

# T08 — O segundo worker volta a ficar Ready e o Deployment ronda roda nele (por último: mexe no cluster)
cat <<YAML | kubectl -n g1b-ronda apply -f - >/dev/null
apiVersion: apps/v1
kind: Deployment
metadata: { name: ronda }
spec:
  replicas: 2
  selector: { matchLabels: { app: ronda } }
  template:
    metadata: { labels: { app: ronda } }
    spec:
      terminationGracePeriodSeconds: 1
      nodeSelector: { kubernetes.io/hostname: $W2 }
      containers:
        - name: ronda
          image: $IMG_BUSYBOX
          command: [sleep, "360000"]
YAML
kubectl -n g1b-ronda rollout status deploy/ronda --timeout=180s
m_guarda_kubelet "$W2"
no "$W2" sh -c "systemctl disable kubelet >/dev/null 2>&1; systemctl stop kubelet"
# O nó leva cerca de 40 segundos para ser marcado como NotReady.
espera 180 m_no_fora "$W2"

date +%s > "$D/.inicio"
