# Lab 71 — NetworkPolicy

**Cenário.**
- namespace `dados`: o banco `db` (Service `db`, porta 80) e um pod `vizinho`.
- namespace `app` (label `time=app`): pods `api` (label `papel=api`) e `intruso` (label `papel=outro`).
- namespace `publico`: o Service `site`.

Hoje todo mundo fala com todo mundo.

## Tarefas
1. Em `dados`, crie a política `negar-tudo`: nenhum pod do namespace aceita conexões de entrada.
2. Em `dados`, crie a política `permitir-api`: os pods `app=db` aceitam conexões na porta TCP 80 **somente**
   de pods com `papel=api` que estejam em namespaces com o label `time=app`.
3. Em `app`, crie a política `api-saida`: os pods `papel=api` só podem abrir conexões para pods do namespace
   `dados` na porta TCP 80 e para o DNS (porta 53, UDP e TCP).

## Como testar
```bash
kubectl -n app exec api -- wget -qO- -T 3 http://db.dados          # deve responder "db"
kubectl -n app exec intruso -- wget -qO- -T 3 http://db.dados      # deve dar timeout
kubectl -n dados exec vizinho -- wget -qO- -T 3 http://db          # deve dar timeout
kubectl -n app exec api -- wget -qO- -T 3 http://site.publico      # deve dar timeout depois da tarefa 3
```
Todo namespace tem o label automático `kubernetes.io/metadata.name=<nome>`: use-o para selecionar `dados`.

Corrigir: `ambiente/cka verificar 71`
