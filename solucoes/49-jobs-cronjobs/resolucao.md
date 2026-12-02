# Resolução do lab 49 — Jobs e CronJobs

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 49
- **Duração alvo**: 6 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/49-jobs-cronjobs/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 49`)

## Abertura (até 20 segundos)

"Resolução do lab 49. Rode uma tarefa em paralelo até completar, agende uma tarefa recorrente, dispare uma execução manual e conserte um Job que só falha."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 49`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Job calculo concluído — 3 execuções com sucesso, 2 em paralelo, no máximo 2 novas tentativas
2. CronJob limpeza a cada 5 minutos, sem execuções simultâneas, guardando 2 execuções bem-sucedidas
3. Job limpeza-manual criado a partir do CronJob e concluído
4. O Job importacao terminou com sucesso

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"O create job gera a base; completions, parallelism e backoffLimit entram no YAML."

```bash
cat <<'YAML' | kubectl -n lote apply -f -
apiVersion: batch/v1
kind: Job
metadata:
  name: calculo
spec:
  completions: 3      # quantas execuções com sucesso
  parallelism: 2      # quantos pods ao mesmo tempo
  backoffLimit: 2     # quantas novas tentativas antes de marcar como falho
  template:
    spec:
      restartPolicy: Never      # Job não aceita Always
      containers:
        - name: calculo
          image: busybox:1.37
          command: ["sh", "-c", "echo ok"]
YAML
```

### Passo 2

"CronJob: o create resolve nome, imagem e agenda; os outros campos entram por patch (ou edit)."

```bash
kubectl -n lote create cronjob limpeza --image=busybox:1.37 --schedule='*/5 * * * *' -- date
kubectl -n lote patch cronjob limpeza -p '{"spec":{"concurrencyPolicy":"Forbid","successfulJobsHistoryLimit":2}}'
```

### Passo 3

"Execução fora de hora: um Job criado a partir do template do CronJob."

```bash
kubectl -n lote create job limpeza-manual --from=cronjob/limpeza
```

### Passo 4

"O log mostra 'can't open '/dados/entrada.csv''. O template de um Job é imutável: exporta, apaga e recria."

```bash
kubectl -n lote logs job/importacao --tail=3 || true
kubectl -n lote delete job importacao
kubectl -n lote create job importacao --image=busybox:1.37 -- sh -c 'echo importado'
kubectl -n lote wait --for=condition=Complete job/calculo job/limpeza-manual job/importacao --timeout=180s
kubectl -n lote get jobs,cronjobs
```

## Conferência

```bash
ambiente/cka verificar 49
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Job calculo concluído — 3 execuções com sucesso, 2 em paralelo, no máximo 2 novas tentativas** — kubectl create job calculo --image=busybox:1.37 --dry-run=client -o yaml -- sh -c 'echo ok' e acrescente completions: 3, parallelism: 2 e backoffLimit: 2 em spec.
- **CronJob limpeza a cada 5 minutos, sem execuções simultâneas, guardando 2 execuções bem-sucedidas** — kubectl create cronjob limpeza --image=busybox:1.37 --schedule='*/5 * * * *' -- date ; depois concurrencyPolicy: Forbid e successfulJobsHistoryLimit: 2.
- **Job limpeza-manual criado a partir do CronJob e concluído** — kubectl -n lote create job limpeza-manual --from=cronjob/limpeza
- **O Job importacao terminou com sucesso** — kubectl -n lote logs job/importacao mostra o erro. O template de um Job não pode ser alterado: salve o YAML, apague o Job, corrija o comando e crie de novo.

## Antes de gravar
- [ ] `ambiente/cka lab 49` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 49` depois
