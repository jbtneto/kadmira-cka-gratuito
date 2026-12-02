# Lab 60 — Recursos, limites e quotas

**Onde:** namespaces `cota` e `cota-cheia`.

## Tarefas
1. Em `cota`, o pod `enorme` pede mais CPU do que qualquer nó tem. Ele precisa de `100m`. Conserte.
2. Em `cota`, crie o LimitRange `padroes`: todo container que não declarar recursos recebe **request** de
   `100m` de CPU e `64Mi` de memória, e **limite** de `200m` e `128Mi`.
3. Em `cota`, crie a ResourceQuota `teto`: no máximo `5` pods, `1` CPU e `1Gi` de memória em requests.
4. Em `cota-cheia`, o Deployment `lotado` pede 4 réplicas e só tem 2. Não há pod em `Pending` nem em erro.
   Descubra o motivo e faça as 4 réplicas rodarem, **mantendo uma quota** no namespace.
5. Crie a PriorityClass `critico` com valor `100000` e, em `cota`, o pod `pagamento` (imagem `busybox:1.37`,
   comando `sleep 360000`) que a utilize.

> Faça a tarefa 1 antes das tarefas 2 e 3: com a quota de CPU no ar, todo pod novo precisa declarar request
> (o LimitRange da tarefa 2 resolve isso para os pods seguintes).

## Para investigar
```bash
kubectl -n cota describe pod enorme | tail -3
kubectl -n cota-cheia get deploy,rs,pods
kubectl -n cota-cheia describe rs | tail -5
kubectl -n cota-cheia describe quota
```

Corrigir: `ambiente/cka verificar 60`
