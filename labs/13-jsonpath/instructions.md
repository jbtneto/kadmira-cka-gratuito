# Lab 13 — Extrair dados do cluster

**Cenário.** Boa parte das tarefas da prova termina com "grave a resposta no arquivo tal". O corretor compara o
conteúdo: cabeçalho a mais ou coluna a mais é resposta errada.

**Onde:** namespace `inventario`. Respostas em `~/cka/13/`.

## Tarefas
1. `imagens.txt`: as imagens usadas pelos pods do namespace, **sem repetição**, uma por linha, em ordem alfabética.
2. `pods-por-no.txt`: uma linha por pod, com o nome do pod e o nome do nó em que ele está. Sem cabeçalho.
3. `mais-antigo.txt`: só o nome do pod mais antigo do namespace.
4. `ips-nos.txt`: o endereço IP interno (`InternalIP`) de cada nó do cluster, um por linha.
5. `nao-rodando.txt`: o nome dos pods do namespace que não estão na fase `Running`.

## Para consultar
```bash
kubectl get pod <pod> -o yaml | less          # veja onde o dado mora antes de escrever o caminho
kubectl get pods -o jsonpath='{.items[*].metadata.name}'
kubectl get pods -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{end}'
kubectl get pods -o custom-columns=NOME:.metadata.name --no-headers
kubectl get pods --sort-by=.metadata.creationTimestamp
kubectl get pods --field-selector=status.phase=Running
```
Página da documentação: "JSONPath Support".

Corrigir: `ambiente/cka verificar 13`
