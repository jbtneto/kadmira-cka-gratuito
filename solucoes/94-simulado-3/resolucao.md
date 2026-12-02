# Resolução do lab 94 — Simulado 3 — 10 tarefas em 75 minutos

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 94
- **Duração alvo**: 25 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/94-simulado-3/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 94`)

## Abertura (até 20 segundos)

"Resolução do lab 94. Terceira prova completa — Jobs e CronJobs, rollback, securityContext, Secrets, afinidade, Services, volume em Released, nó fora do ar e DaemonSet. Nota de corte de 66%."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 94`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. T01 (8%) Job relatorio com 3 execuções concluídas, uma por vez
2. T02 (8%) CronJob limpeza a cada 5 minutos, guardando 2 Jobs concluídos
3. T03 (10%) Deployment site de volta à versão que funcionava, com 3 réplicas prontas
4. T04 (10%) Pod seguro — usuário 1001, raiz somente leitura, sem capabilities
5. T05 (8%) Secret banco entregue ao pod cliente-db como DB_USUARIO e DB_SENHA
6. T06 (10%) Primeiro worker com o label camada=dados e o pod cache rodando só em nós com esse label
7. T07 (10%) Service interno expõe o Deployment site na porta 8080
8. T08 (12%) PV pv-prova3 (o mesmo) ligado ao PVC recuperado
9. T09 (12%) O segundo worker voltou a ficar Ready
10. T10 (12%) DaemonSet coletor com um pod pronto em todos os nós, inclusive no control plane

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"T09 primeiro: nó fora do ar atrapalha o resto. No nó, o kubelet está parado. Só iniciar."

```bash
# dentro do nó cka-worker2:
systemctl is-active kubelet || true
# dentro do nó cka-worker2:
systemctl start kubelet
```

### Passo 2

"T03) O histórico mostra duas revisões; a atual tem imagem que não existe. undo volta para a anterior."

```bash
kubectl -n prova3 rollout history deploy/site
kubectl -n prova3 rollout undo deploy/site
```

### Passo 3

"T05) Secret com dois literais."

```bash
kubectl -n prova3 create secret generic banco --from-literal=usuario=app --from-literal=senha=tr0que-me
```

### Passo 4

"T06) Label no nó."

```bash
kubectl label node "cka-worker" camada=dados
```

### Passo 5

"T07) expose cria o Service com o seletor do Deployment. port é a do Service; target-port, a do pod."

```bash
kubectl -n prova3 expose deploy site --name=interno --port=8080 --target-port=80
```

### Passo 6

"T08) Released: tira o claimRef e o PV volta para Available, com os dados."

```bash
kubectl patch pv pv-prova3 --type=json -p='[{"op":"remove","path":"/spec/claimRef"}]'
cat <<YAML | kubectl -n prova3 apply -f -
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
kubectl -n prova3 rollout status deploy/site --timeout=180s
```

### Passo 7

"O nó que acabou de voltar demora alguns segundos para aceitar pods: espera o DaemonSet cobrir todos os nós."

```bash
kubectl -n prova3 wait --for=condition=Complete job/relatorio --timeout=240s
kubectl -n prova3 wait --for=condition=Ready pod/seguro pod/cliente-db pod/cache --timeout=180s
```

## Conferência

```bash
ambiente/cka verificar 94
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **T01 (8%) Job relatorio com 3 execuções concluídas, uma por vez** — kubectl create job gera a base; acrescente completions: 3 e parallelism: 1 em spec.
- **T02 (8%) CronJob limpeza a cada 5 minutos, guardando 2 Jobs concluídos** — kubectl create cronjob limpeza --image=busybox:1.37 --schedule='*/5 * * * *' -- ... e successfulJobsHistoryLimit: 2.
- **T03 (10%) Deployment site de volta à versão que funcionava, com 3 réplicas prontas** — kubectl -n prova3 rollout history deploy/site e kubectl rollout undo.
- **T04 (10%) Pod seguro — usuário 1001, raiz somente leitura, sem capabilities** — runAsUser no pod ou no container; readOnlyRootFilesystem e capabilities.drop [ALL] no container.
- **T05 (8%) Secret banco entregue ao pod cliente-db como DB_USUARIO e DB_SENHA** — kubectl create secret generic banco --from-literal=... e env com valueFrom.secretKeyRef.
- **T06 (10%) Primeiro worker com o label camada=dados e o pod cache rodando só em nós com esse label** — kubectl label node + nodeSelector ou nodeAffinity no pod.
- **T07 (10%) Service interno expõe o Deployment site na porta 8080** — kubectl -n prova3 expose deploy site --name=interno --port=8080 --target-port=80
- **T08 (12%) PV pv-prova3 (o mesmo) ligado ao PVC recuperado** — PV em Released: remova spec.claimRef e crie o PVC com volumeName: pv-prova3 e a classe prova3.
- **T09 (12%) O segundo worker voltou a ficar Ready** — No nó: systemctl status kubelet. O serviço está parado: systemctl start kubelet.
- **T10 (12%) DaemonSet coletor com um pod pronto em todos os nós, inclusive no control plane** — Copie um Deployment gerado, troque kind para DaemonSet, tire replicas e strategy, e acrescente a toleration do taint node-role.kubernetes.io/control-plane.

## Antes de gravar
- [ ] `ambiente/cka lab 94` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 94` depois
