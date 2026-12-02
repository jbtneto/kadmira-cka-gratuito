# Lab 54 — Autoscaling com HPA

**Cenário.** O Deployment `calculo` passa o dia com a CPU no talo e tem uma réplica só. Pediram autoscaling.
O metrics-server já está instalado.

**Onde:** namespace `pico`.

## Tarefas
1. Dê ao container do `calculo` um **request de CPU de 50m** e um **limite de 100m**.
2. Crie um HPA chamado `calculo`: mínimo 2 réplicas, máximo 6, alvo de **50% de uso de CPU**.
3. Espere o HPA ler a métrica e escalar.
4. Configure o HPA para esperar **30 segundos** de estabilidade antes de reduzir réplicas.

## Para observar
```bash
kubectl top pods -n pico
kubectl -n pico get hpa -w
kubectl -n pico describe hpa calculo
```
O que aparece na coluna TARGETS antes de o Deployment ter request de CPU?

Corrigir: `ambiente/cka verificar 54` (o item 3 leva de um a dois minutos para ficar verde)
