# Lab 49 — Jobs e CronJobs

**Onde:** namespace `lote`.

## Tarefas
1. Crie o Job `calculo` (imagem `busybox:1.37`, comando `sh -c 'echo ok'`) que precise terminar com sucesso
   **3 vezes**, rodando **2 pods por vez**, com no máximo **2 novas tentativas** em caso de falha.
2. Crie o CronJob `limpeza` (imagem `busybox:1.37`, comando `date`) que rode **a cada 5 minutos**, nunca com
   duas execuções ao mesmo tempo, guardando o histórico de **2** execuções bem-sucedidas.
3. Sem esperar o horário, dispare agora uma execução do CronJob, num Job chamado `limpeza-manual`.
4. O Job `importacao` falhou. O arquivo que ele tenta ler não existe e não vai existir: o comando correto é
   só `echo importado`. Faça o Job `importacao` terminar com sucesso.

## Para observar
```bash
kubectl -n lote get jobs,cronjobs,pods
kubectl -n lote describe job importacao | tail -8
kubectl -n lote logs job/importacao
```

Corrigir: `ambiente/cka verificar 49`
