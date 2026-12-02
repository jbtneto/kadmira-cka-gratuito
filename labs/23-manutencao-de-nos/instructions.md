# Lab 23 — Manutenção de nós

**Cenário.** O nó `cka-worker` vai passar por manutenção. No namespace `turno` rodam o Deployment `caixa`
(4 réplicas, protegido pelo PDB `caixa-pdb`), o Deployment `rascunho` e o pod `avulso`.

## Tarefas
1. **Esvazie** o nó `cka-worker`: nenhum pod de aplicação deve ficar nele. O comando vai falhar nas primeiras
   tentativas: leia a mensagem e decida o que fazer.
2. Depois da "manutenção", **devolva** o nó ao cluster e marque-o com o label `manutencao=feita`.
3. Confirme que o `caixa` continua com 4 réplicas prontas.
4. Grave em `~/cka/23/interrupcoes.txt` quantas interrupções o PDB `caixa-pdb` permite neste momento.

## Para observar
```bash
kubectl -n turno get pods -o wide -w          # em outro terminal, durante o drain
kubectl get nodes
kubectl -n turno get pdb
```
O que aconteceu com o pod `avulso`? E com o `rascunho`, que só pode rodar no `cka-worker`?

Corrigir: `ambiente/cka verificar 23`
