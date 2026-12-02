# Resolução do lab 59 — Scheduling — escolher o nó com seletor, afinidade, taints e tolerations

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 59
- **Duração alvo**: 6 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/59-scheduling/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 59`)

## Abertura (até 20 segundos)

"Resolução do lab 59. Duas cargas não são agendadas por motivos diferentes (seletor de nó e taint). Resolva cada uma e fixe um pod num nó pelo nome."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 59`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. O relatorio roda no primeiro worker, mantendo o nodeSelector disco=ssd
2. Deployment treino com 2 réplicas, só no nó dedicado (toleration + node affinity)
3. Pod direto rodando no primeiro worker, fixado pelo nome do nó

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"'0/3 nodes are available: ... didn't match Pod's node affinity/selector'. O Deployment está certo; falta o label."

```bash
kubectl label node "cka-worker" disco=ssd
kubectl -n agenda rollout status deploy/relatorio --timeout=120s
```

### Passo 2

"Toleration deixa o pod ENTRAR no nó com taint; não obriga a ir para lá. Quem obriga é a affinity."

```bash
cat <<'YAML' | kubectl -n agenda apply -f -
apiVersion: apps/v1
kind: Deployment
metadata:
  name: treino
spec:
  replicas: 2
  selector:
    matchLabels: { app: treino }
  template:
    metadata:
      labels: { app: treino }
    spec:
      tolerations:
        - { key: dedicado, operator: Equal, value: gpu, effect: NoSchedule }
      affinity:
        nodeAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            nodeSelectorTerms:
              - matchExpressions:
                  - { key: hardware, operator: In, values: ["gpu"] }
      terminationGracePeriodSeconds: 2
      containers:
        - name: treino
          image: busybox:1.37
          command: ["sleep", "360000"]
YAML
kubectl -n agenda rollout status deploy/treino --timeout=120s
```

### Passo 3

"nodeName fura o scheduler: o kubelet daquele nó assume o pod direto. Não respeita taint nem recursos."

```bash
kubectl -n agenda run direto --image=busybox:1.37 --overrides="{\"spec\":{\"nodeName\":\"cka-worker\"}}" --command -- sleep 360000
kubectl -n agenda wait --for=condition=Ready pod/direto --timeout=120s
```

> Este bloco saiu do script com aspas e barras de escape. Na gravação, digite os comandos
> equivalentes um a um, como no roteiro da aula 59.

## Conferência

```bash
ambiente/cka verificar 59
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **O relatorio roda no primeiro worker, mantendo o nodeSelector disco=ssd** — kubectl -n agenda describe pod -l app=relatorio mostra o motivo. A correção é no nó: kubectl label node cka-worker disco=ssd
- **Deployment treino com 2 réplicas, só no nó dedicado (toleration + node affinity)** — kubectl describe node cka-worker2 | grep -i taint. O pod precisa de tolerations para dedicado=gpu:NoSchedule e de nodeAffinity exigindo hardware=gpu.
- **Pod direto rodando no primeiro worker, fixado pelo nome do nó** — spec.nodeName: cka-worker. Com kubectl run: --overrides='{"spec":{"nodeName":"cka-worker"}}'

## Antes de gravar
- [ ] `ambiente/cka lab 59` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 59` depois
