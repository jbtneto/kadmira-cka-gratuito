# Resolução do lab 23 — Manutenção de nós — cordon, drain e uncordon

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 23
- **Duração alvo**: 6 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/23-manutencao-de-nos/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 23`)

## Abertura (até 20 segundos)

"Resolução do lab 23. Esvazie um worker para manutenção, entenda o que impede o drain, devolva o nó ao cluster e leia o que um PodDisruptionBudget permite."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 23`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. O primeiro worker foi esvaziado (o pod avulso, que não tinha controlador, não existe mais)
2. O primeiro worker voltou a aceitar pods e tem o label manutencao=feita
3. O Deployment caixa continua com as 4 réplicas prontas
4. Arquivo ~/cka/23/interrupcoes.txt com quantas interrupções o PDB caixa-pdb permite agora

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"O drain faz cordon e depois pede a remoção (eviction) de cada pod. Só com --ignore-daemonsets ele para: há um pod com emptyDir (os dados somem) e um pod sem controlador (ninguém vai recriá-lo). As duas flags abaixo dizem 'eu sei, pode remover'."

```bash
kubectl drain "cka-worker" --ignore-daemonsets --delete-emptydir-data --force --timeout=180s
```

### Passo 2

"O PDB (minAvailable 3 de 4) fez o drain tirar um pod do caixa por vez. O avulso foi apagado e não volta."

```bash
kubectl -n turno get pods -o wide
```

### Passo 3

"Fim da manutenção: uncordon. O nó volta a receber pods novos; os que saíram não voltam sozinhos."

```bash
kubectl uncordon "cka-worker"
kubectl label node "cka-worker" manutencao=feita
```

### Passo 4

"Conferir a aplicação (o rascunho, preso ao nó por nodeSelector, estava Pending e agora volta)."

```bash
kubectl -n turno rollout status deploy/caixa --timeout=180s
```

### Passo 5

"Com 4 prontos e mínimo de 3, uma interrupção é permitida."

```bash
kubectl -n turno get pdb caixa-pdb -o jsonpath='{.status.disruptionsAllowed}' > ~/cka/23/interrupcoes.txt
cat ~/cka/23/interrupcoes.txt; echo
```

## Conferência

```bash
ambiente/cka verificar 23
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **O primeiro worker foi esvaziado (o pod avulso, que não tinha controlador, não existe mais)** — kubectl drain cka-worker --ignore-daemonsets falha duas vezes: por causa de um pod com emptyDir e de um pod sem controlador. A mensagem de erro diz qual flag acrescentar.
- **O primeiro worker voltou a aceitar pods e tem o label manutencao=feita** — kubectl uncordon cka-worker && kubectl label node cka-worker manutencao=feita
- **O Deployment caixa continua com as 4 réplicas prontas** — O drain respeita o PDB e remove um pod por vez. Espere o rollout: kubectl -n turno get pods -o wide
- **Arquivo ~/cka/23/interrupcoes.txt com quantas interrupções o PDB caixa-pdb permite agora** — kubectl -n turno get pdb caixa-pdb (coluna ALLOWED DISRUPTIONS) ou -o jsonpath='{.status.disruptionsAllowed}'

## Antes de gravar
- [ ] `ambiente/cka lab 23` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 23` depois
