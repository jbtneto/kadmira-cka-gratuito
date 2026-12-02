# Lab 33 — ServiceAccount com permissão de cluster

**Cenário.** Um agente de monitoramento vai rodar no namespace `monitor` e precisa ler a lista de nós do
cluster. Hoje o namespace está vazio.

## Tarefas
1. Crie a ServiceAccount `coletor` em `monitor` e o pod `agente` (imagem `busybox:1.37`, comando
   `sleep 360000`) usando essa conta.
2. Dê à `coletor` permissão de `get`, `list` e `watch` em **nós**, no cluster inteiro, com a ClusterRole
   `leitor-de-nos` e a ClusterRoleBinding `coletor-nos`. Nada além disso.
3. Gere um token da `coletor` e grave em `~/cka/33/token.txt`.

## Como testar
```bash
kubectl auth can-i list nodes --as=system:serviceaccount:monitor:coletor      # yes
kubectl auth can-i delete nodes --as=system:serviceaccount:monitor:coletor    # no
kubectl -n monitor exec agente -- cat /var/run/secrets/kubernetes.io/serviceaccount/namespace
```

Corrigir: `ambiente/cka verificar 33`
