# Lab 51 — Init containers e sidecars

**Onde:** namespace `esteira`.

## Tarefas
1. Crie o pod `site`: um **init container** (imagem `busybox:1.37`) grava um arquivo `index.html` contendo a
   palavra `pronto` num volume compartilhado, e o container principal (`nginx:1.27-alpine`) serve esse arquivo.
2. O Deployment `app` grava o log em `/var/log/app/app.log`, dentro do container. Por isso `kubectl logs` não
   mostra nada. Acrescente ao pod um **sidecar** chamado `leitor` (imagem `busybox:1.37`) que jogue esse
   arquivo na saída padrão, sem alterar o container `app`.
3. O pod `espera-banco` não sai de `Init:0/1`. Descubra o que ele está esperando e faça o pod iniciar,
   **sem alterar o pod**.

## Para investigar
```bash
kubectl -n esteira get pods
kubectl -n esteira logs deploy/app                # vazio
kubectl -n esteira logs espera-banco -c aguarda
kubectl -n esteira describe pod espera-banco | grep -A8 'Init Containers'
```

Corrigir: `ambiente/cka verificar 51`
