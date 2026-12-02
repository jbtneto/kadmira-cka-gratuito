# Lab 46 — Comando, argumentos e variáveis de ambiente

**Onde:** namespace `config`. Imagem para os pods novos: `busybox:1.37`.

## Tarefas
1. Crie o pod `eco` (política de reinício `Never`) que execute o comando `echo` com dois argumentos:
   `ambiente:` e o valor da variável de ambiente `AMBIENTE`, que deve valer `producao`.
   O log esperado é `ambiente: producao`.
2. O Deployment `relogio` não sobe. Descubra o motivo e conserte.
3. Crie o pod `infos` (comando `sleep 360000`) com duas variáveis preenchidas pelo próprio Kubernetes:
   `NO`, com o nome do nó onde o pod roda, e `MEU_IP`, com o IP do pod.

## Como testar
```bash
kubectl -n config logs eco
kubectl -n config describe pod -l app=relogio | tail -8
kubectl -n config exec infos -- env | grep -E "NO=|MEU_IP="
```

Corrigir: `ambiente/cka verificar 46`
