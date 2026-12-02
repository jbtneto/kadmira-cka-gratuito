# Resolução do lab 58 — Afinidade de nó — obrigatória, preferida e por exclusão

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 58
- **Duração alvo**: 6 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/58-afinidade-de-no/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 58`)

## Abertura (até 20 segundos)

"Resolução do lab 58. Os workers têm labels de disco e de zona. Faça cada carga cair onde deve com nodeAffinity, usando os operadores In, NotIn e a forma preferida."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 58`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. As 2 réplicas do Deployment banco rodam só em nós com disco=ssd, por afinidade obrigatória
2. O pod relatorio prefere a zona b (peso 50), sem exigir
3. O pod ferramenta nunca cai em nó com disco=hdd, usando o operador NotIn

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

```bash
cat <<YAML | kubectl -n alocacao apply -f -
# 1) Obrigatória: required...IgnoredDuringExecution. Se nenhum nó servir, o pod fica Pending.
apiVersion: apps/v1
kind: Deployment
metadata: { name: banco }
spec:
  replicas: 2
  selector: { matchLabels: { app: banco } }
  template:
    metadata: { labels: { app: banco } }
    spec:
      terminationGracePeriodSeconds: 1
      affinity:
        nodeAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            nodeSelectorTerms:
              - matchExpressions:
                  - { key: disco, operator: In, values: [ssd] }
      containers:
        - { name: banco, image: $IMG_BUSYBOX, command: [sleep, "360000"] }
---
# 2) Preferida: uma lista com peso (1 a 100). O scheduler soma pontos; não é garantia.
apiVersion: v1
kind: Pod
metadata: { name: relatorio }
spec:
  affinity:
    nodeAffinity:
      preferredDuringSchedulingIgnoredDuringExecution:
        - weight: 50
          preference:
            matchExpressions:
              - { key: zona, operator: In, values: [b] }
  containers:
    - { name: relatorio, image: $IMG_BUSYBOX, command: [sleep, "360000"] }
---
# 3) NotIn exclui. Nó sem o label disco também passa: NotIn é verdadeiro quando a chave não existe.
apiVersion: v1
kind: Pod
metadata: { name: ferramenta }
spec:
  affinity:
    nodeAffinity:
      requiredDuringSchedulingIgnoredDuringExecution:
        nodeSelectorTerms:
          - matchExpressions:
              - { key: disco, operator: NotIn, values: [hdd] }
  containers:
    - { name: ferramenta, image: $IMG_BUSYBOX, command: [sleep, "360000"] }
YAML
kubectl -n alocacao rollout status deploy/banco --timeout=120s
kubectl -n alocacao wait --for=condition=Ready pod/relatorio pod/ferramenta --timeout=120s
kubectl -n alocacao get pods -o wide
```

## Conferência

```bash
ambiente/cka verificar 58
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **As 2 réplicas do Deployment banco rodam só em nós com disco=ssd, por afinidade obrigatória** — affinity.nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution.nodeSelectorTerms[].matchExpressions: key disco, operator In, values [ssd].
- **O pod relatorio prefere a zona b (peso 50), sem exigir** — preferredDuringSchedulingIgnoredDuringExecution é uma lista de { weight, preference: { matchExpressions } }.
- **O pod ferramenta nunca cai em nó com disco=hdd, usando o operador NotIn** — matchExpressions: key disco, operator NotIn, values [hdd]. Nós sem o label disco também passam nesse filtro; o control plane fica de fora por causa do taint.

## Antes de gravar
- [ ] `ambiente/cka lab 58` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 58` depois
