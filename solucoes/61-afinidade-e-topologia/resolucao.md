# Resolução do lab 61 — Afinidade entre pods e distribuição por nó

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 61
- **Duração alvo**: 8 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/61-afinidade-e-topologia/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 61`)

## Abertura (até 20 segundos)

"Resolução do lab 61. Separe réplicas em nós diferentes, cole um pod no mesmo nó de outro e distribua um Deployment de forma equilibrada."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 61`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Deployment cache com 2 réplicas, nunca duas no mesmo nó (anti-afinidade obrigatória)
2. Pod colado rodando no mesmo nó do pod banco (afinidade obrigatória)
3. Deployment front com 4 réplicas distribuídas de forma equilibrada entre os nós (diferença máxima de 1)

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

```bash
cat <<'YAML' | kubectl -n espalha apply -f -
# 1) Anti-afinidade: "não me coloque num nó (topologyKey hostname) que já tenha um pod app=cache".
#    Com 2 workers livres cabem 2 réplicas; a terceira ficaria Pending.
apiVersion: apps/v1
kind: Deployment
metadata:
  name: cache
spec:
  replicas: 2
  selector:
    matchLabels: { app: cache }
  template:
    metadata:
      labels: { app: cache }
    spec:
      affinity:
        podAntiAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            - labelSelector:
                matchLabels: { app: cache }
              topologyKey: kubernetes.io/hostname
      terminationGracePeriodSeconds: 2
      containers:
        - { name: cache, image: busybox:1.37, command: ["sleep", "360000"] }
---
# 2) Afinidade: "coloque-me num nó que já tenha um pod app=banco".
apiVersion: v1
kind: Pod
metadata:
  name: colado
spec:
  affinity:
    podAffinity:
      requiredDuringSchedulingIgnoredDuringExecution:
        - labelSelector:
            matchLabels: { app: banco }
          topologyKey: kubernetes.io/hostname
  terminationGracePeriodSeconds: 2
  containers:
    - { name: colado, image: busybox:1.37, command: ["sleep", "360000"] }
---
# 3) Spread: a diferença de pods app=front entre os nós não passa de maxSkew.
#    Armadilha: por padrão, o nó do control plane entra na conta mesmo tendo taint (nodeTaintsPolicy: Ignore).
#    Ele fica com zero pods, a diferença para os workers chega a 2 e as réplicas 3 e 4 ficam Pending.
#    nodeTaintsPolicy: Honor tira da conta os nós cujo taint o pod não tolera.
apiVersion: apps/v1
kind: Deployment
metadata:
  name: front
spec:
  replicas: 4
  selector:
    matchLabels: { app: front }
  template:
    metadata:
      labels: { app: front }
    spec:
      topologySpreadConstraints:
        - maxSkew: 1
          topologyKey: kubernetes.io/hostname
          whenUnsatisfiable: DoNotSchedule
          nodeTaintsPolicy: Honor
          labelSelector:
            matchLabels: { app: front }
      terminationGracePeriodSeconds: 2
      containers:
        - { name: front, image: busybox:1.37, command: ["sleep", "360000"] }
YAML
kubectl -n espalha rollout status deploy/cache --timeout=120s
kubectl -n espalha rollout status deploy/front --timeout=120s
kubectl -n espalha wait --for=condition=Ready pod/colado --timeout=120s
kubectl -n espalha get pods -o wide
```

## Conferência

```bash
ambiente/cka verificar 61
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Deployment cache com 2 réplicas, nunca duas no mesmo nó (anti-afinidade obrigatória)** — podAntiAffinity.requiredDuringSchedulingIgnoredDuringExecution com labelSelector app=cache e topologyKey kubernetes.io/hostname.
- **Pod colado rodando no mesmo nó do pod banco (afinidade obrigatória)** — podAffinity.requiredDuringSchedulingIgnoredDuringExecution com labelSelector app=banco e topologyKey kubernetes.io/hostname.
- **Deployment front com 4 réplicas distribuídas de forma equilibrada entre os nós (diferença máxima de 1)** — topologySpreadConstraints: maxSkew 1, topologyKey kubernetes.io/hostname, whenUnsatisfiable DoNotSchedule, labelSelector app=front. Parou em 2 réplicas? O control plane, com taint, está entrando na conta com zero pods: acrescente nodeTaintsPolicy: Honor.

## Antes de gravar
- [ ] `ambiente/cka lab 61` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 61` depois
