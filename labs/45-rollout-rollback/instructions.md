# Lab 45 — Rolling update e rollback

**Cenário.** Alguém atualizou o `painel` para uma imagem que não existe. O rollout parou no meio: parte dos
pods é da versão antiga, parte não sobe.

**Onde:** namespace `entregas`. Arquivos em `~/cka/45/`.

## Tarefas
1. Volte o Deployment `painel` para a revisão que funcionava.
2. Configure a estratégia para **nunca ficar abaixo de 4 réplicas** durante uma atualização:
   `maxSurge: 1` e `maxUnavailable: 0`.
3. Publique uma nova versão acrescentando a variável de ambiente `VERSAO=2` ao container e espere concluir.
4. Grave o histórico de revisões em `~/cka/45/historico.txt`.

## Para observar
```bash
kubectl -n entregas rollout status deploy/painel
kubectl -n entregas get rs
kubectl -n entregas rollout history deploy/painel --revision=2
```
Por que, mesmo com a imagem errada, a aplicação não saiu do ar por completo?

Corrigir: `ambiente/cka verificar 45`
