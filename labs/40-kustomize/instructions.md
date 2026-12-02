# Lab 40 — Kustomize

**Cenário.** A aplicação `web` tem uma base em `~/cka/40/base/` usada por todos os ambientes. Produção precisa
de ajustes, e a regra da casa é: **ninguém edita a base**.

## Tarefa
Escreva `~/cka/40/overlays/producao/kustomization.yaml` de forma que o resultado tenha:

1. Tudo no namespace `producao` (ele já existe).
2. Todos os nomes com o prefixo `prod-`.
3. O label `ambiente: producao` nos recursos.
4. O Deployment com **3 réplicas**.
5. Limite de memória de **128Mi** no container `web`, por meio de um patch.
6. O ConfigMap `app-config` com `MODO=producao`, mantendo as outras chaves da base.

Depois aplique o overlay no cluster.

## Comandos úteis
```bash
kubectl kustomize ~/cka/40/overlays/producao     # mostra o YAML final, sem aplicar
kubectl apply -k ~/cka/40/overlays/producao
kubectl diff -k ~/cka/40/overlays/producao
```

Corrigir: `ambiente/cka verificar 40`
