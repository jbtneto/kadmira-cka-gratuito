# Lab 42 — Kustomize: imagens, sufixos e patches

**Cenário.** A base da aplicação `api` está em `~/cka/42/base/` e **não pode ser editada**. Escreva
`~/cka/42/overlays/homolog/kustomization.yaml` e aplique no cluster.

## Tarefas
1. Tudo no namespace `homolog` (já existe), com o sufixo `-hml` nos nomes e a anotação `time: plataforma`.
2. A imagem do container `api` passa a usar a tag `1.28-alpine`, com o transformador de imagens.
3. Remova a variável de ambiente `DEBUG` do container `api` com um patch **JSON 6902**.
4. Acrescente ao Deployment o container `log` (imagem `busybox:1.37`, comando `sleep 360000`) com um patch
   de **mesclagem estratégica**.

## Comandos úteis
```bash
kubectl kustomize ~/cka/42/overlays/homolog      # mostra o resultado sem aplicar
kubectl apply -k ~/cka/42/overlays/homolog
```

Corrigir: `ambiente/cka verificar 42`
