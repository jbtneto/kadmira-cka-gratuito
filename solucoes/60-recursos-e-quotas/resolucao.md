# Resolução do lab 60 — Recursos — requests, limits, LimitRange, ResourceQuota e prioridade

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 60
- **Duração alvo**: 10 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/60-recursos-e-quotas/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 60`)

## Abertura (até 20 segundos)

"Resolução do lab 60. Conserte um pod que pede CPU demais, defina padrões e tetos para um namespace, descubra por que um Deployment parou em duas réplicas e crie uma classe de prioridade."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 60`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. O pod enorme está Running com um request de CPU realista
2. LimitRange padroes em cota — request padrão de 100m e 64Mi, limite padrão de 200m e 128Mi
3. ResourceQuota teto em cota — no máximo 5 pods, 1 CPU e 1Gi de requests
4. O Deployment lotado, em cota-cheia, chegou às 4 réplicas
5. PriorityClass critico (valor 100000) usada pelo pod pagamento, em cota

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"'Insufficient cpu'. Recursos de um pod já criado não se editam assim: exporta, ajusta e recria."

```bash
kubectl -n cota get pod enorme -o yaml | sed 's/cpu: "64"/cpu: 100m/' > ~/cka/enorme.yaml
kubectl replace --force -f ~/cka/enorme.yaml
kubectl -n cota wait --for=condition=Ready pod/enorme --timeout=120s
rm -f ~/cka/enorme.yaml
```

### Passo 2

"LimitRange: valores que a admissão escreve no pod quando o container não declara os seus."

```bash
cat <<'YAML' | kubectl -n cota apply -f -
apiVersion: v1
kind: LimitRange
metadata:
  name: padroes
spec:
  limits:
    - type: Container
      defaultRequest:
        cpu: 100m
        memory: 64Mi
      default:
        cpu: 200m
        memory: 128Mi
YAML
```

### Passo 3

"ResourceQuota: o total do namespace. Com quota de requests, pod sem request é recusado (o LimitRange acima evita isso para os próximos)."

```bash
kubectl -n cota create quota teto --hard=pods=5,requests.cpu=1,requests.memory=1Gi
```

### Passo 4

"Não há pod com erro porque os pods nem chegam a existir: quem reclama é o ReplicaSet."

```bash
kubectl -n cota-cheia describe rs | grep -i 'exceeded quota' | tail -1 || true
kubectl -n cota-cheia describe quota limite
```

### Passo 5

"A quota permite 2 pods. Aumenta para 4; o ReplicaSet tenta de novo sozinho (pode levar alguns segundos)."

```bash
kubectl -n cota-cheia patch quota limite -p '{"spec":{"hard":{"pods":"4"}}}'
kubectl -n cota-cheia rollout status deploy/lotado --timeout=300s
```

### Passo 6

"PriorityClass é recurso de cluster. O pod só referencia pelo nome."

```bash
kubectl create priorityclass critico --value=100000 --description="cargas que nao podem esperar"
kubectl -n cota run pagamento --image=busybox:1.37 --overrides='{"spec":{"priorityClassName":"critico"}}' --command -- sleep 360000
kubectl -n cota wait --for=condition=Ready pod/pagamento --timeout=120s
kubectl -n cota describe quota teto
```

## Conferência

```bash
ambiente/cka verificar 60
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **O pod enorme está Running com um request de CPU realista** — Insufficient cpu. requests de pod não podem ser editados: salve o YAML, ajuste para 100m e use kubectl replace --force.
- **LimitRange padroes em cota — request padrão de 100m e 64Mi, limite padrão de 200m e 128Mi** — kind: LimitRange, spec.limits com type Container, defaultRequest e default. Exemplo na página 'Configure Default CPU Requests and Limits for a Namespace'.
- **ResourceQuota teto em cota — no máximo 5 pods, 1 CPU e 1Gi de requests** — kubectl -n cota create quota teto --hard=pods=5,requests.cpu=1,requests.memory=1Gi
- **O Deployment lotado, em cota-cheia, chegou às 4 réplicas** — Os pods nem aparecem: o erro está no ReplicaSet. kubectl -n cota-cheia describe rs | tail -5 e kubectl -n cota-cheia describe quota.
- **PriorityClass critico (valor 100000) usada pelo pod pagamento, em cota** — kubectl create priorityclass critico --value=100000 e priorityClassName: critico no pod.

## Antes de gravar
- [ ] `ambiente/cka lab 60` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 60` depois
