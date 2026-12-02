# Lab 31 — RBAC

**Cenário.** O time financeiro tem três pedidos de acesso. Cada um deve receber só o que precisa.

**Onde:** namespace `financeiro`.

## Tarefas
1. Crie a ServiceAccount `relatorios`. Ela deve poder **ler pods e os logs deles** (`get`, `list`, `watch` em
   `pods`; `get` em `pods/log`) apenas no namespace `financeiro`.
   Use a Role `leitor-pods` e o RoleBinding `relatorios-leitor`.
2. A usuária `ana` precisa **listar e consultar os nós** do cluster, sem alterar nada.
   Use o ClusterRole `visualiza-nos` e o ClusterRoleBinding `ana-nos`.
3. O Deployment `coletor` deveria listar ConfigMaps, mas o log dele só mostra erro. A Role `le-config` está
   certa. Descubra o que está errado e conserte, sem dar permissão a mais.

## Como conferir sozinho
```bash
kubectl auth can-i list pods -n financeiro --as=system:serviceaccount:financeiro:relatorios
kubectl auth can-i list nodes --as=ana
kubectl -n financeiro logs deploy/coletor --tail=3
```

Corrigir: `ambiente/cka verificar 31`
