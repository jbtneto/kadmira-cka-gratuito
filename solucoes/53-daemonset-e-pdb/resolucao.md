# Resolução do lab 53 — DaemonSet e PodDisruptionBudget

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 53
- **Duração alvo**: 6 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/53-daemonset-e-pdb/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 53`)

## Abertura (até 20 segundos)

"Resolução do lab 53. Coloque um agente em todos os nós, outro só nos nós com um label, e proteja um Deployment de manutenções com um PodDisruptionBudget."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 53`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. PodDisruptionBudget atendimento-pdb garante pelo menos 2 pods disponíveis
2. DaemonSet coletor-logs com um pod pronto em cada nó, inclusive no control plane
3. DaemonSet agente-ssd só nos nós com o label disco=ssd

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"PDB: vale para remoções voluntárias (drain, eviction), não para queda de nó."

```bash
kubectl -n vigia create poddisruptionbudget atendimento-pdb --selector=app=atendimento --min-available=2
```

### Passo 2

"DaemonSet: parte de um Deployment gerado, troca o kind e tira replicas e strategy. A toleration deixa o pod entrar no control plane; o nodeSelector restringe aos nós com o label."

```bash
cat <<'YAML' | kubectl -n vigia apply -f -
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: coletor-logs
spec:
  selector:
    matchLabels: { app: coletor-logs }
  template:
    metadata:
      labels: { app: coletor-logs }
    spec:
      tolerations:
        - key: node-role.kubernetes.io/control-plane
          operator: Exists
          effect: NoSchedule
      terminationGracePeriodSeconds: 2
      containers:
        - name: coletor
          image: busybox:1.37
          command: ["sleep", "360000"]
---
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: agente-ssd
spec:
  selector:
    matchLabels: { app: agente-ssd }
  template:
    metadata:
      labels: { app: agente-ssd }
    spec:
      nodeSelector:
        disco: ssd
      terminationGracePeriodSeconds: 2
      containers:
        - name: agente
          image: busybox:1.37
          command: ["sleep", "360000"]
YAML
kubectl -n vigia rollout status ds/coletor-logs --timeout=180s
kubectl -n vigia rollout status ds/agente-ssd --timeout=180s
kubectl -n vigia get ds,pdb
```

## Conferência

```bash
ambiente/cka verificar 53
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **PodDisruptionBudget atendimento-pdb garante pelo menos 2 pods disponíveis** — kubectl -n vigia create poddisruptionbudget atendimento-pdb --selector=app=atendimento --min-available=2
- **DaemonSet coletor-logs com um pod pronto em cada nó, inclusive no control plane** — Não existe kubectl create daemonset: gere um Deployment com dry-run, troque kind para DaemonSet e apague replicas e strategy. Para o control plane, falta uma toleration.
- **DaemonSet agente-ssd só nos nós com o label disco=ssd** — nodeSelector: { disco: ssd } no template do pod. kubectl get nodes -l disco=ssd mostra quantos são.

## Antes de gravar
- [ ] `ambiente/cka lab 53` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 53` depois
