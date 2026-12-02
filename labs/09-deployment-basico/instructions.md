# Lab 09 — Deployment e ReplicaSet

**Cenário.** Namespace `vitrine`:
- o Deployment `api`, com 1 réplica;
- o ReplicaSet `fila`, com 2 pods que não sobem.

## Tarefas
1. Crie o Deployment `web` com 3 réplicas da imagem `nginx:1.27-alpine`. Os pods precisam ter, além do label
   `app=web`, o label `camada=front`.
2. Faça os 2 pods do ReplicaSet `fila` rodarem com a imagem `busybox:1.37`. Não apague o ReplicaSet.
3. Escale o Deployment `api` para 4 réplicas.

## Como investigar
```bash
kubectl -n vitrine get deploy,rs,pods
kubectl -n vitrine describe pod -l app=fila | grep -A6 Events
```

Corrigir: `ambiente/cka verificar 09`
