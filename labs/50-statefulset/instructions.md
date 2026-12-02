# Lab 50 — StatefulSet e Service headless

**Onde:** namespace `banco`. Arquivos em `~/cka/50/`. A imagem é `nginx:1.27-alpine`, fazendo o papel de um banco.

## Tarefas
1. Crie o Service `db`, **headless**, na porta 80, para os pods com o label `app=db`.
2. Crie o StatefulSet `db` com **3 réplicas**, ligado ao Service `db`, em que cada pod tenha o próprio volume
   de `50Mi` (modelo de volume chamado `dados`), montado em `/usr/share/nginx/html`.
3. De dentro de um pod, resolva o nome DNS estável do pod `db-1` e grave a saída em `~/cka/50/db-1.txt`.
4. Reduza o StatefulSet para **2 réplicas**. Não apague nenhum PVC.

## Para observar
```bash
kubectl -n banco get pods -w          # a ordem em que os pods nascem e morrem
kubectl -n banco get pvc
kubectl -n banco get svc db
```
Por que o PVC `dados-db-2` continua existindo depois da redução?

Corrigir: `ambiente/cka verificar 50`
