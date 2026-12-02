#!/usr/bin/env bash
# Solução comentada do lab 94 (simulado 3).
set -euo pipefail
. "$(dirname "$0")/../../ambiente/lib.sh"
ns=prova3

# T09 primeiro: nó fora do ar atrapalha o resto. No nó, o kubelet está parado. Só iniciar.
no "$W2" systemctl is-active kubelet || true
no "$W2" systemctl start kubelet

# T03) O histórico mostra duas revisões; a atual tem imagem que não existe. undo volta para a anterior.
kubectl -n $ns rollout history deploy/site
kubectl -n $ns rollout undo deploy/site

# T05) Secret com dois literais.
kubectl -n $ns create secret generic banco --from-literal=usuario=app --from-literal=senha=tr0que-me
# T06) Label no nó.
kubectl label node "$W1" camada=dados
# T07) expose cria o Service com o seletor do Deployment. port é a do Service; target-port, a do pod.
kubectl -n $ns expose deploy site --name=interno --port=8080 --target-port=80

# T08) Released: tira o claimRef e o PV volta para Available, com os dados.
kubectl patch pv pv-prova3 --type=json -p='[{"op":"remove","path":"/spec/claimRef"}]'

cat <<YAML | kubectl -n $ns apply -f -
# T01) completions = quantas vezes precisa dar certo; parallelism = quantas ao mesmo tempo.
apiVersion: batch/v1
kind: Job
metadata: { name: relatorio }
spec:
  completions: 3
  parallelism: 1
  template:
    spec:
      restartPolicy: Never
      containers:
        - { name: relatorio, image: $IMG_BUSYBOX, command: [echo, ok] }
---
# T02) O limite de histórico fica no spec do CronJob, não no do Job.
apiVersion: batch/v1
kind: CronJob
metadata: { name: limpeza }
spec:
  schedule: "*/5 * * * *"
  successfulJobsHistoryLimit: 2
  jobTemplate:
    spec:
      template:
        spec:
          restartPolicy: OnFailure
          containers:
            - { name: limpeza, image: $IMG_BUSYBOX, command: [echo, limpando] }
---
# T04) Usuário no pod; raiz somente leitura e capabilities no container.
apiVersion: v1
kind: Pod
metadata: { name: seguro }
spec:
  securityContext: { runAsUser: 1001 }
  containers:
    - name: seguro
      image: $IMG_BUSYBOX
      command: [sleep, "360000"]
      securityContext:
        readOnlyRootFilesystem: true
        capabilities: { drop: [ALL] }
---
# T05) Cada variável aponta para uma chave do Secret.
apiVersion: v1
kind: Pod
metadata: { name: cliente-db }
spec:
  containers:
    - name: cliente-db
      image: $IMG_BUSYBOX
      command: [sleep, "360000"]
      env:
        - name: DB_USUARIO
          valueFrom: { secretKeyRef: { name: banco, key: usuario } }
        - name: DB_SENHA
          valueFrom: { secretKeyRef: { name: banco, key: senha } }
---
# T06) nodeSelector basta para "só em nós com o label".
apiVersion: v1
kind: Pod
metadata: { name: cache }
spec:
  nodeSelector: { camada: dados }
  containers:
    - { name: cache, image: $IMG_BUSYBOX, command: [sleep, "360000"] }
---
# T08) volumeName garante que o PVC pega este PV.
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: recuperado }
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: prova3
  volumeName: pv-prova3
  resources: { requests: { storage: 1Gi } }
---
# T10) DaemonSet não tem replicas. Para entrar no control plane, tolera o taint dele.
apiVersion: apps/v1
kind: DaemonSet
metadata: { name: coletor }
spec:
  selector: { matchLabels: { app: coletor } }
  template:
    metadata: { labels: { app: coletor } }
    spec:
      terminationGracePeriodSeconds: 1
      tolerations:
        - { key: node-role.kubernetes.io/control-plane, operator: Exists, effect: NoSchedule }
      containers:
        - { name: coletor, image: $IMG_BUSYBOX, command: [sleep, "360000"] }
YAML

espera 180 kubectl wait --for=condition=Ready "node/$W2" --timeout=5s
kubectl -n $ns rollout status deploy/site --timeout=180s
# O nó que acabou de voltar demora alguns segundos para aceitar pods: espera o DaemonSet cobrir todos os nós.
espera 240 sh -c "[ \"\$(kubectl -n $ns get ds coletor -o jsonpath='{.status.numberReady}')\" = \"\$(kubectl get nodes --no-headers | wc -l | tr -d ' ')\" ]"
kubectl -n $ns wait --for=condition=Complete job/relatorio --timeout=240s
kubectl -n $ns wait --for=condition=Ready pod/seguro pod/cliente-db pod/cache --timeout=180s
espera 60 sh -c "[ \"\$(kubectl -n $ns get pvc recuperado -o jsonpath='{.status.phase}')\" = Bound ]"
