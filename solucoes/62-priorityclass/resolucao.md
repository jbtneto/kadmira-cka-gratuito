# Resolução do lab 62 — PriorityClass — quem fica quando falta espaço

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 62
- **Duração alvo**: 5 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/62-priorityclass/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 62`)

## Abertura (até 20 segundos)

"Resolução do lab 62. Crie duas classes de prioridade e aplique-as a uma carga crítica e a uma carga de lote que não pode desalojar ninguém."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 62`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. PriorityClass critica (valor 100000) e baixa (valor 100, sem preempção), nenhuma como padrão global
2. Os pods do Deployment pagamentos têm prioridade 100000
3. O pod lote usa a classe baixa

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"PriorityClass é recurso do cluster. Valor maior = mais importante. As do sistema ficam acima de 2 bilhões."

```bash
kubectl create priorityclass critica --value=100000 --description="cargas que não podem esperar"
```

### Passo 2

"preemptionPolicy Never: o pod fica na frente da fila, mas não derruba ninguém para entrar."

```bash
kubectl create priorityclass baixa --value=100 --preemption-policy=Never --description="lote"
kubectl get priorityclass
```

### Passo 3

"No Deployment, o campo vai no template. O rollout recria os pods já com a prioridade."

```bash
kubectl -n prioridade patch deployment pagamentos -p '{"spec":{"template":{"spec":{"priorityClassName":"critica"}}}}'
kubectl -n prioridade rollout status deploy/pagamentos --timeout=120s
```

### Passo 4

"Pod solto: o YAML precisa do campo. O valor numérico (spec.priority) é preenchido pela API."

```bash
kubectl -n prioridade run lote --image=busybox:1.37 --overrides='{"spec":{"priorityClassName":"baixa"}}' --command -- sleep 360000
kubectl -n prioridade wait --for=condition=Ready pod/lote --timeout=120s
kubectl -n prioridade get pods -o custom-columns=NOME:.metadata.name,CLASSE:.spec.priorityClassName,VALOR:.spec.priority
```

## Conferência

```bash
ambiente/cka verificar 62
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **PriorityClass critica (valor 100000) e baixa (valor 100, sem preempção), nenhuma como padrão global** — kubectl create priorityclass critica --value=100000 e kubectl create priorityclass baixa --value=100 --preemption-policy=Never
- **Os pods do Deployment pagamentos têm prioridade 100000** — spec.template.spec.priorityClassName: critica. O campo priority do pod é preenchido sozinho a partir da classe.
- **O pod lote usa a classe baixa** — kubectl run não tem opção para isso: gere o YAML e acrescente priorityClassName: baixa.

## Antes de gravar
- [ ] `ambiente/cka lab 62` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 62` depois
