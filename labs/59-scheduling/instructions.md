# Lab 59 — Scheduling: escolher o nó

**Cenário.** O nó `cka-worker2` foi reservado para cargas de GPU: tem o taint `dedicado=gpu:NoSchedule` e o
label `hardware=gpu`.

**Onde:** namespace `agenda`.

## Tarefas
1. O Deployment `relatorio` exige nós com disco SSD e está `Pending`. O nó `cka-worker` tem SSD, mas ninguém
   avisou o Kubernetes. Faça o `relatorio` rodar **sem alterar o Deployment**.
2. Crie o Deployment `treino` (imagem `busybox:1.37`, comando `sleep 360000`, 2 réplicas, label `app=treino`)
   que rode **apenas** no nó dedicado. Não remova o taint.
3. Crie o pod `direto` (imagem `busybox:1.37`, comando `sleep 360000`) fixado no nó `cka-worker` pelo
   **nome do nó**, sem passar pelo scheduler.

## Para investigar
```bash
kubectl -n agenda get pods -o wide
kubectl -n agenda describe pod <pod> | tail -5      # a linha FailedScheduling explica tudo
kubectl describe node cka-worker2 | grep -A3 -i taints
kubectl get nodes --show-labels
```

Corrigir: `ambiente/cka verificar 59`
