#!/usr/bin/env bash
# Quatro defeitos: tag de imagem com erro de digitação, PVC inexistente, variável obrigatória ausente e seletor errado.
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
limpar() { limpa_ns pane; }
limpar
[ "${1:-}" = limpar ] && exit 0
kubectl create namespace pane
cat <<YAML | kubectl -n pane apply -f -
apiVersion: apps/v1
kind: Deployment
metadata: { name: front }
spec:
  replicas: 2
  selector: { matchLabels: { app: front } }
  template:
    metadata: { labels: { app: front } }
    spec:
      containers:
        - name: nginx
          image: nginx:1.27-alpnie
          ports: [{ containerPort: 80 }]
---
apiVersion: v1
kind: Service
metadata: { name: front }
spec:
  selector: { app: frontend }
  ports: [{ port: 80, targetPort: 80 }]
---
apiVersion: apps/v1
kind: Deployment
metadata: { name: api }
spec:
  replicas: 1
  selector: { matchLabels: { app: api } }
  template:
    metadata: { labels: { app: api } }
    spec:
      terminationGracePeriodSeconds: 2
      containers:
        - name: api
          image: $IMG_BUSYBOX
          command: ["sleep", "360000"]
          volumeMounts: [{ name: dados, mountPath: /dados }]
      volumes:
        - name: dados
          persistentVolumeClaim: { claimName: api-dados }
---
apiVersion: apps/v1
kind: Deployment
metadata: { name: fila }
spec:
  replicas: 1
  selector: { matchLabels: { app: fila } }
  template:
    metadata: { labels: { app: fila } }
    spec:
      terminationGracePeriodSeconds: 2
      containers:
        - name: fila
          image: $IMG_BUSYBOX
          command:
            - sh
            - -c
            - '[ -n "\$FILA_MODO" ] || { echo "ERRO: variavel de ambiente FILA_MODO obrigatoria (valores: ativo, pausado)"; exit 1; }; echo "fila em modo \$FILA_MODO"; sleep 360000'
YAML
espera 90 sh -c "kubectl -n pane get pods | grep -qE 'ImagePull|ErrImage'"
espera 90 sh -c "kubectl -n pane get pods -l app=fila | grep -qE 'CrashLoop|Error'"
