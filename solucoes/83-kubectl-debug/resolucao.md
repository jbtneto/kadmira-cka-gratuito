# Resolução do lab 83 — kubectl debug — investigar o que não tem shell e o que não fica de pé

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 83
- **Duração alvo**: 6 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/83-kubectl-debug/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 83`)

## Abertura (até 20 segundos)

"Resolução do lab 83. Um container sem shell e outro que morre ao iniciar. Use container efêmero e cópia de depuração para olhar dentro dos dois."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 83`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. O pod minimo tem o container efêmero investigador, apontado para o container app
2. ~/cka/83/processo.txt tem o comando do processo 1 do container app
3. O pod quebrado-debug é uma cópia do quebrado que fica Running, com o comando trocado

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"Container efêmero: entra no pod que já está rodando, sem reiniciar nada. --target faz ele compartilhar os processos do container app. Na prova você usaria -it e um shell; aqui o script não é interativo, então o container fica vivo com um sleep."

```bash
kubectl -n depura debug minimo --image=busybox:1.37 --target=app -c investigador -- sleep 360000
```

### Passo 2

"De dentro do efêmero, o processo 1 é o do container alvo."

```bash
kubectl -n depura exec minimo -c investigador -- ps
kubectl -n depura exec minimo -c investigador -- sh -c "tr '\0' ' ' < /proc/1/cmdline" > ~/cka/83/processo.txt
cat ~/cka/83/processo.txt
```

### Passo 3

"O pod quebrado morre antes de qualquer exec. O log mostra o motivo imediato..."

```bash
kubectl -n depura logs quebrado || true
```

### Passo 4

"...e a cópia com outro comando deixa o container de pé para investigar o ambiente (arquivos, variáveis)."

```bash
kubectl -n depura debug quebrado --copy-to=quebrado-debug --container=app -- sleep 360000
kubectl -n depura wait --for=condition=Ready pod/quebrado-debug --timeout=120s
kubectl -n depura exec quebrado-debug -c app -- ls /config || true
```

## Conferência

```bash
ambiente/cka verificar 83
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **O pod minimo tem o container efêmero investigador, apontado para o container app** — kubectl -n depura debug minimo -it --image=busybox:1.37 --target=app -c investigador -- sh. Sem -it, passe um comando que não termina (sleep).
- **~/cka/83/processo.txt tem o comando do processo 1 do container app** — Com --target o container efêmero enxerga os processos do alvo: ps dentro dele. O processo 1 também aparece em /proc/1/cmdline.
- **O pod quebrado-debug é uma cópia do quebrado que fica Running, com o comando trocado** — kubectl -n depura debug quebrado --copy-to=quebrado-debug --container=app -- sleep 360000

## Antes de gravar
- [ ] `ambiente/cka lab 83` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 83` depois
