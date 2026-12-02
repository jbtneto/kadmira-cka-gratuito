# Resolução do lab 93 — Simulado 2 — 10 tarefas em 75 minutos

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 93
- **Duração alvo**: 25 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/93-simulado-2/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 93`)

## Abertura (até 20 segundos)

"Resolução do lab 93. Segunda prova completa, com tarefas diferentes do simulado 1 — RBAC de cluster, rollout, pods com dois containers, prioridade, manutenção de nó, storage, NetworkPolicy, kubeconfig e troubleshooting. Nota de corte de 66%."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 93`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. T01 (8%) A ServiceAccount inspetor (prova2) lê nós do cluster inteiro
2. T02 (10%) Deployment loja na imagem nginx:1.28-alpine com 4 réplicas prontas
3. T03 (10%) Pod duplo com os containers web e leitor dividindo um emptyDir
4. T04 (8%) PriorityClass alta (50000) usada pelo pod urgente
5. T05 (8%) O segundo worker não recebe pods novos, e os que já estão lá continuam
6. T06 (12%) PV pv-prova2, PVC dados e pod grava escrevendo em /dados
7. T07 (12%) NetworkPolicy so-front — só pods papel=front chegam na api, porta 80
8. T08 (10%) Contexto prova2 no kubeconfig, com o namespace prova2
9. T09 (14%) Deployment fila com as 2 réplicas prontas
10. T10 (8%) ~/cka/93/nos.txt com o nome e a versão do kubelet de cada nó

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"T01) Nó é recurso do cluster: ClusterRole + ClusterRoleBinding."

```bash
kubectl create clusterrole ver-nos --verb=get,list --resource=nodes
kubectl create clusterrolebinding inspetor-nos --clusterrole=ver-nos --serviceaccount=prova2:inspetor
```

### Passo 2

"T02) Imagem e réplicas. O nome do container é o da imagem usada no create deployment: nginx."

```bash
kubectl -n prova2 set image deploy/loja nginx=nginx:1.28-alpine
kubectl -n prova2 scale deploy/loja --replicas=4
```

### Passo 3

"T03) Dois containers, um volume. Cada container monta o mesmo emptyDir no caminho que precisa. T04) A classe é do cluster; o pod só cita o nome."

```bash
kubectl create priorityclass alta --value=50000
cat <<YAML | kubectl -n prova2 apply -f -
apiVersion: v1
kind: Pod
metadata: { name: duplo }
spec:
  containers:
    - name: web
      image: $IMG_NGINX
      volumeMounts: [{ name: pagina, mountPath: /usr/share/nginx/html }]
    - name: leitor
      image: $IMG_BUSYBOX
      command: [sleep, "360000"]
      volumeMounts: [{ name: pagina, mountPath: /dados }]
  volumes:
    - { name: pagina, emptyDir: {} }
---
apiVersion: v1
kind: Pod
metadata: { name: urgente }
spec:
  priorityClassName: alta
  containers:
    - { name: urgente, image: $IMG_BUSYBOX, command: [sleep, "360000"] }
---
# T06) PV e PVC casam por classe, modo de acesso e tamanho (o PV precisa ser maior ou igual).
apiVersion: v1
kind: PersistentVolume
metadata: { name: pv-prova2 }
spec:
  capacity: { storage: 100Mi }
  accessModes: [ReadWriteOnce]
  storageClassName: prova2
  hostPath: { path: /mnt/prova2 }
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: dados }
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: prova2
  resources: { requests: { storage: 50Mi } }
---
apiVersion: v1
kind: Pod
metadata: { name: grava }
spec:
  containers:
    - name: grava
      image: $IMG_BUSYBOX
      command: [sleep, "360000"]
      volumeMounts: [{ name: dados, mountPath: /dados }]
  volumes:
    - name: dados
      persistentVolumeClaim: { claimName: dados }
---
# T07) Só entrada, só para app=api, só de papel=front, só na porta 80.
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: so-front }
spec:
  podSelector: { matchLabels: { app: api } }
  policyTypes: [Ingress]
  ingress:
    - from: [{ podSelector: { matchLabels: { papel: front } } }]
      ports: [{ protocol: TCP, port: 80 }]
YAML
```

### Passo 4

"T05) cordon marca o nó como não agendável. drain também expulsaria os pods: não é o que se pede."

```bash
kubectl cordon "cka-worker2"
```

### Passo 5

"T08) Um contexto novo reaproveitando o cluster e o usuário do contexto atual."

```bash
atual="$(kubectl config current-context)"
cluster="$(kubectl config view -o jsonpath="{.contexts[?(@.name==\"$atual\")].context.cluster}")"
usuario="$(kubectl config view -o jsonpath="{.contexts[?(@.name==\"$atual\")].context.user}")"
kubectl config set-context prova2 --cluster="$cluster" --user="$usuario" --namespace=prova2
```

> Este bloco saiu do script com aspas e barras de escape. Na gravação, digite os comandos
> equivalentes um a um, como no roteiro da aula 93.

### Passo 6

"T09) Primeiro defeito: Pending, FailedScheduling por nodeSelector que nenhum nó tem. Remove o seletor."

```bash
kubectl -n prova2 describe pod -l app=fila | grep -m1 -i "didn't match" || true
kubectl -n prova2 patch deploy fila --type=json -p='[{"op":"remove","path":"/spec/template/spec/nodeSelector"}]'
```

### Passo 7

"Segundo defeito, que só aparece depois do primeiro: o comando é slep. Conserte e confira de novo."

```bash
kubectl -n prova2 patch deploy fila --type=json -p='[{"op":"replace","path":"/spec/template/spec/containers/0/command","value":["sleep","360000"]}]'
```

### Passo 8

"T10) custom-columns sem cabeçalho."

```bash
kubectl get nodes -o custom-columns=NOME:.metadata.name,VERSAO:.status.nodeInfo.kubeletVersion --no-headers > ~/cka/93/nos.txt
kubectl -n prova2 rollout status deploy/loja --timeout=180s
kubectl -n prova2 rollout status deploy/fila --timeout=180s
kubectl -n prova2 wait --for=condition=Ready pod/duplo pod/urgente pod/grava --timeout=180s
```

## Conferência

```bash
ambiente/cka verificar 93
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **T01 (8%) A ServiceAccount inspetor (prova2) lê nós do cluster inteiro** — ClusterRole com get,list em nodes + ClusterRoleBinding para --serviceaccount=prova2:inspetor. Role não serve: nó não tem namespace.
- **T02 (10%) Deployment loja na imagem nginx:1.28-alpine com 4 réplicas prontas** — kubectl -n prova2 set image deploy/loja nginx=nginx:1.28-alpine e kubectl scale. Espere o rollout.
- **T03 (10%) Pod duplo com os containers web e leitor dividindo um emptyDir** — Dois containers, um volume emptyDir montado nos dois (web em /usr/share/nginx/html, leitor em /dados).
- **T04 (8%) PriorityClass alta (50000) usada pelo pod urgente** — kubectl create priorityclass alta --value=50000 e priorityClassName no pod.
- **T05 (8%) O segundo worker não recebe pods novos, e os que já estão lá continuam** — kubectl cordon <nó>. Não é drain: os pods ficam.
- **T06 (12%) PV pv-prova2, PVC dados e pod grava escrevendo em /dados** — PV 100Mi, hostPath /mnt/prova2, classe prova2, RWO. PVC 50Mi com a mesma classe. Pod monta o PVC.
- **T07 (12%) NetworkPolicy so-front — só pods papel=front chegam na api, porta 80** — podSelector app=api, policyTypes Ingress, from podSelector papel=front, ports TCP 80.
- **T08 (10%) Contexto prova2 no kubeconfig, com o namespace prova2** — kubectl config set-context prova2 --cluster=<o atual> --user=<o atual> --namespace=prova2. Veja os nomes em kubectl config get-contexts.
- **T09 (14%) Deployment fila com as 2 réplicas prontas** — Dois defeitos: um nodeSelector que nenhum nó atende e um erro de digitação no comando.
- **T10 (8%) ~/cka/93/nos.txt com o nome e a versão do kubelet de cada nó** — kubectl get nodes -o custom-columns=NOME:.metadata.name,VERSAO:.status.nodeInfo.kubeletVersion --no-headers

## Antes de gravar
- [ ] `ambiente/cka lab 93` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 93` depois
