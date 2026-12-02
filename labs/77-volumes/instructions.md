# Lab 77 — Volumes

**Onde:** namespace `oficina`.

## Tarefas
1. Crie o pod `duo` com dois containers que compartilham um volume:
   - `escritor` (`busybox:1.37`): grava a data em `/dados/hora.txt` a cada 2 segundos;
   - `leitor` (`nginx:1.27-alpine`): serve esse arquivo; a montagem dele deve ser **somente leitura**.
2. Crie o pod `cache` (`busybox:1.37`, `sleep 360000`) com um volume **em memória**, limitado a `64Mi`,
   montado em `/cache`.
3. Crie o pod `logs-no` (`busybox:1.37`, `sleep 360000`) no nó `cka-worker`, montando o diretório `/var/log`
   **do nó** em `/host-logs`, somente leitura.
4. O pod `projetado` está parado em `ContainerCreating`. Descubra o que falta e faça-o iniciar, sem alterar o
   pod. A aplicação espera encontrar o arquivo `/etc/tema/cor` (qualquer cor serve).

## Para investigar
```bash
kubectl -n oficina get pods
kubectl -n oficina describe pod projetado | tail -5
kubectl explain pod.spec.volumes.emptyDir
kubectl explain pod.spec.volumes.hostPath
```

Corrigir: `ambiente/cka verificar 77`
