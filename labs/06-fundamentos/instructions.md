# Lab 06 — Fundamentos

**Onde:** namespaces `base` (já existe, com cinco pods) e `estudo` (você cria). Arquivos em `~/cka/06/`.

## Tarefas
1. Crie o namespace `estudo` com o label `fase=inicio`.
2. No namespace `estudo`, crie o pod `duplo` com **dois containers**: `web` (imagem `nginx:1.27-alpine`) e
   `aux` (imagem `busybox:1.37`, comando `sleep 360000`).
3. No namespace `base`, quais pods têm `ambiente=prod` **e** `camada=back`? Grave os nomes em
   `~/cka/06/prod-back.txt`.
4. Ainda em `base`: anote todos os pods `camada=front` com `responsavel=time-a`, e remova o label
   `temporario` do pod `p3`.
5. O arquivo `~/cka/06/pod.yaml` deveria criar o pod `consertado`, mas a API recusa. Corrija o arquivo e crie o pod.

## Para se orientar
```bash
kubectl -n base get pods --show-labels
kubectl get pods -l chave=valor,outra=valor
kubectl explain pod.spec.containers
kubectl apply -f ~/cka/06/pod.yaml
```

Corrigir: `ambiente/cka verificar 06`
