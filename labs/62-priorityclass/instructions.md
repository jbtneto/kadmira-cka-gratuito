# Lab 62 — PriorityClass

**Cenário.** O cluster vai receber cargas de lote, e o time quer garantir que o Deployment `pagamentos`
(namespace `prioridade`) nunca fique sem lugar por causa delas.

## Tarefas
1. Crie duas PriorityClasses:
   - `critica`, valor `100000`;
   - `baixa`, valor `100`, que **não** desaloja outros pods.
   Nenhuma delas pode ser o padrão do cluster.
2. Faça os pods do Deployment `pagamentos` usarem a classe `critica`.
3. Crie o pod `lote` (imagem `busybox:1.37`, comando `sleep 360000`) com a classe `baixa`.

## Como conferir
```bash
kubectl get priorityclass
kubectl -n prioridade get pods -o custom-columns=NOME:.metadata.name,CLASSE:.spec.priorityClassName,VALOR:.spec.priority
```

Corrigir: `ambiente/cka verificar 62`
