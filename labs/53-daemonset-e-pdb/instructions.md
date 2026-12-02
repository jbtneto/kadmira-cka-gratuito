# Lab 53 — DaemonSet e PodDisruptionBudget

**Onde:** namespace `vigia`. O nó `cka-worker` tem o label `disco=ssd`.

## Tarefas
1. Crie o PodDisruptionBudget `atendimento-pdb` garantindo **no mínimo 2 pods** do Deployment `atendimento`
   disponíveis durante manutenções voluntárias (drain).
2. Crie o DaemonSet `coletor-logs` (imagem `busybox:1.37`, comando `sleep 360000`) com um pod em **todos**
   os nós, inclusive no control plane.
3. Crie o DaemonSet `agente-ssd` (mesma imagem e comando) que rode **somente** nos nós com o label `disco=ssd`.

## Para observar
```bash
kubectl -n vigia get ds,pdb
kubectl -n vigia get pods -o wide
kubectl describe node cka-control-plane | grep -i taint
```

Corrigir: `ambiente/cka verificar 53`
