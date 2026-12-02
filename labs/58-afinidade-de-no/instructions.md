# Lab 58 — Afinidade de nó

**Cenário.** Os dois workers ganharam labels:

| Nó | `disco` | `zona` |
|---|---|---|
| `cka-worker` | `ssd` | `a` |
| `cka-worker2` | `hdd` | `b` |

**Onde:** namespace `alocacao`. Imagem: `busybox:1.37`, comando `sleep 360000`.

## Tarefas
1. Deployment `banco`, 2 réplicas: só pode rodar em nós com `disco=ssd`. Use afinidade **obrigatória**.
2. Pod `relatorio`: **prefere** nós da zona `b`, com peso 50, mas pode rodar em qualquer um.
3. Pod `ferramenta`: não pode rodar em nó com `disco=hdd`. Use o operador `NotIn`.

## Como conferir
```bash
kubectl get nodes -L disco,zona
kubectl -n alocacao get pods -o wide
kubectl explain pod.spec.affinity.nodeAffinity --recursive | head -30
```

Corrigir: `ambiente/cka verificar 58`
