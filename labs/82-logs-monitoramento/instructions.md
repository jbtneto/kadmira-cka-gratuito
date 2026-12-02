# Lab 82 — Logs, eventos e consumo de recursos

**Onde:** namespace `observa`. Respostas em arquivos dentro de `~/cka/82/`.

## Tarefas
1. Entre os pods com o label `app=carga`, qual consome mais CPU? Grave **só o nome** em `mais-cpu.txt`.
2. O pod `duplo` tem dois containers. Grave em `erros.txt` **apenas as linhas com `ERRO`** do container
   `auditoria`.
3. O pod `caiu` reinicia o tempo todo e o log atual quase nunca mostra nada útil. Grave em `motivo.txt`
   o log da **execução anterior** do container.
4. Grave em `avisos.txt` os eventos do tipo `Warning` do namespace.

## Lembretes
```bash
kubectl top pods -n observa
kubectl -n observa logs <pod> -c <container>
kubectl -n observa logs <pod> --previous
kubectl -n observa get events --sort-by=.lastTimestamp
```

Corrigir: `ambiente/cka verificar 82`
