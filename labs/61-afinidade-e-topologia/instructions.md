# Lab 61 — Afinidade entre pods e distribuição

**Onde:** namespace `espalha`. Já existe o pod `banco` (label `app=banco`), rodando num dos workers.
Imagem para tudo: `busybox:1.37`, comando `sleep 360000`.

## Tarefas
1. Crie o Deployment `cache` (label `app=cache`, 2 réplicas) de modo que **duas réplicas nunca fiquem no
   mesmo nó**.
2. Crie o pod `colado` que rode **obrigatoriamente no mesmo nó** em que estiver o pod `banco`, sem citar o
   nome do nó.
3. Crie o Deployment `front` (label `app=front`, 4 réplicas) distribuído de forma **equilibrada** entre os
   nós: a diferença entre o nó com mais e o nó com menos réplicas não pode passar de 1.

## Para observar
```bash
kubectl -n espalha get pods -o wide
kubectl explain pod.spec.affinity.podAntiAffinity.requiredDuringSchedulingIgnoredDuringExecution
kubectl explain pod.spec.topologySpreadConstraints
```
O que acontece com o `cache` se você pedir 3 réplicas?
Se o `front` parar em 2 réplicas, leia o evento `FailedScheduling` com atenção: quantos nós entraram na conta?

Corrigir: `ambiente/cka verificar 61`
