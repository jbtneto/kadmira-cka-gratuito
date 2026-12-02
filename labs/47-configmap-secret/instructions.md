# Lab 47 — ConfigMaps e Secrets

**Onde:** namespace `cadastro`.

## Tarefas
1. Crie o ConfigMap `app-config` com `APP_MODO=producao` e `APP_COR=verde`.
   Crie o Secret `db-credenciais` (tipo genérico) com `usuario=app` e `senha=S3nh4-Forte`.
2. No Deployment `cadastro`:
   - todas as chaves do ConfigMap devem virar variáveis de ambiente;
   - a chave `senha` do Secret deve virar a variável `DB_SENHA`.
3. Ainda no `cadastro`, monte o ConfigMap `app-config` como volume em `/etc/app`.
4. O Deployment `fila` não sobe. Descubra o motivo e conserte **sem alterar o Deployment**.

## Como conferir sozinho
```bash
kubectl -n cadastro exec deploy/cadastro -- env | grep -E 'APP_|DB_'
kubectl -n cadastro exec deploy/cadastro -- ls /etc/app
kubectl -n cadastro get pods
```

Corrigir: `ambiente/cka verificar 47`
