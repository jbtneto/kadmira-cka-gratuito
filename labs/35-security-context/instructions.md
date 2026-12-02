# Lab 35 — securityContext

**Onde:** namespace `restrito`. Todos os pods usam a imagem `busybox:1.37` com o comando `sleep 360000`.

## Tarefas
1. Pod `sem-root`: roda como usuário `1000` e grupo `3000`. Monte um `emptyDir` em `/dados` cujos arquivos
   pertençam ao grupo `2000`.
2. Pod `imutavel`: o sistema de arquivos raiz é somente leitura. O container ainda precisa conseguir
   escrever em `/tmp`.
3. Pod `rede`: remove todas as capabilities, acrescenta só `NET_ADMIN` e proíbe ganho de privilégio.

## Como testar
```bash
kubectl -n restrito exec sem-root -- id
kubectl -n restrito exec sem-root -- ls -ld /dados
kubectl -n restrito exec imutavel -- touch /teste          # Read-only file system
kubectl -n restrito exec imutavel -- touch /tmp/teste      # funciona
```

Corrigir: `ambiente/cka verificar 35`
