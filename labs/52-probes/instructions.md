# Lab 52 — Probes

**Onde:** namespace `central`.

## Tarefas
1. O Deployment `atendimento` (nginx, 3 réplicas) não tem probes. Acrescente **readiness** e **liveness**
   do tipo HTTP, caminho `/`, porta `80`.
2. O Deployment `faturamento` reinicia sem parar. Descubra por quê e conserte **sem remover a liveness**.
   O container cria o arquivo `/tmp/pronto` quando termina de iniciar.

## Para observar
```bash
kubectl -n central get pods
kubectl -n central describe pod -l app=faturamento | tail -12
kubectl -n central get deploy faturamento -o yaml | grep -B2 -A8 livenessProbe
```

Corrigir: `ambiente/cka verificar 52`
