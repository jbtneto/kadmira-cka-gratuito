# Resolução do lab 09 — Deployment e ReplicaSet — criar, consertar e escalar

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 09
- **Duração alvo**: 5 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/09-deployment-basico/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 09`)

## Abertura (até 20 segundos)

"Resolução do lab 09. Crie um Deployment do zero, conserte um ReplicaSet cujos pods não sobem e escale uma aplicação que já existe."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 09`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Deployment web com 3 réplicas prontas da imagem nginx:1.27-alpine e o label camada=front nos pods
2. Os 2 pods do ReplicaSet fila estão Running com a imagem busybox:1.37
3. Deployment api com 4 réplicas prontas

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"O comando create deployment não aceita label extra. Gera o YAML, acrescenta o label no template e aplica."

```bash
kubectl -n vitrine create deployment web --image=nginx:1.27-alpine --replicas=3 --dry-run=client -o yaml |
  sed 's/^        app: web$/        app: web\n        camada: front/' | kubectl apply -f -
kubectl -n vitrine rollout status deploy/web --timeout=120s
```

### Passo 2

"Os pods estão em ErrImagePull: a tag não existe. Corrige a imagem no ReplicaSet..."

```bash
kubectl -n vitrine describe pod -l app=fila | grep -m1 -i "failed\|pull" || true
kubectl -n vitrine set image rs/fila fila=busybox:1.37
```

### Passo 3

"...e apaga os pods. O ReplicaSet não troca pod que já existe: só usa o template novo em pod novo."

```bash
kubectl -n vitrine delete pod -l app=fila --wait=false
```

### Passo 4

"Escalar não cria ReplicaSet novo: o atual cresce."

```bash
kubectl -n vitrine scale deployment api --replicas=4
kubectl -n vitrine rollout status deploy/api --timeout=120s
kubectl -n vitrine get deploy,rs
```

## Conferência

```bash
ambiente/cka verificar 09
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Deployment web com 3 réplicas prontas da imagem nginx:1.27-alpine e o label camada=front nos pods** — kubectl create deployment não aceita label extra: gere o YAML com --dry-run=client -o yaml e acrescente camada: front em spec.template.metadata.labels.
- **Os 2 pods do ReplicaSet fila estão Running com a imagem busybox:1.37** — Corrigir a imagem no ReplicaSet não muda os pods que já existem. Depois do kubectl set image rs/fila, apague os pods para o ReplicaSet criar outros.
- **Deployment api com 4 réplicas prontas** — kubectl -n vitrine scale deployment api --replicas=4

## Antes de gravar
- [ ] `ambiente/cka lab 09` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 09` depois
