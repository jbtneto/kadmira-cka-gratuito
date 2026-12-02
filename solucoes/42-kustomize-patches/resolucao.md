# Resolução do lab 42 — Kustomize — imagens, sufixos e os dois tipos de patch

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 42
- **Duração alvo**: 8 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/42-kustomize-patches/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 42`)

## Abertura (até 20 segundos)

"Resolução do lab 42. Escreva o overlay de homologação trocando a tag da imagem, removendo uma variável com patch JSON e acrescentando um sidecar com patch de mesclagem, sem tocar na base."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 42`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Recursos em homolog com o sufixo -hml e a anotação time=plataforma
2. O container api usa a tag 1.28-alpine, trocada pelo transformador de imagens
3. A variável DEBUG saiu do container api (patch JSON 6902)
4. O Deployment ganhou o container auxiliar log, sem perder o api

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

```bash
o=~/cka/42/overlays/homolog
```

### Passo 2

"Um arquivo só. Transformadores cuidam do que vale para todos os recursos; patches, do que é específico."

```bash
cat > "$o/kustomization.yaml" <<'YAML'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
  - ../../base
namespace: homolog
nameSuffix: -hml
commonAnnotations:
  time: plataforma
# Troca a tag sem patch. O name é o nome da imagem como está na base, sem tag.
images:
  - name: nginx
    newTag: 1.28-alpine
patches:
  # Patch JSON 6902: operações com caminho exato. Bom para REMOVER e para mexer em um item de lista.
  # O target aponta para o nome da BASE (api), não para o nome final (api-hml).
  - target: { kind: Deployment, name: api }
    patch: |-
      - op: remove
        path: /spec/template/spec/containers/0/env/0
  # Patch de mesclagem estratégica: um pedaço do objeto. A lista containers é mesclada pelo campo name,
  # então declarar só o container log ACRESCENTA, sem apagar o api.
  - patch: |-
      apiVersion: apps/v1
      kind: Deployment
      metadata:
        name: api
      spec:
        template:
          spec:
            containers:
              - name: log
                image: busybox:1.37
                command: [sleep, "360000"]
YAML
```

### Passo 3

"Sempre renderize antes de aplicar: erro de recuo aparece aqui."

```bash
kubectl kustomize "$o" | grep -E "name:|image:|DEBUG|REGIAO"
kubectl apply -k "$o"
kubectl -n homolog rollout status deploy/api-hml --timeout=180s
```

## Conferência

```bash
ambiente/cka verificar 42
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Recursos em homolog com o sufixo -hml e a anotação time=plataforma** — No kustomization.yaml do overlay: namespace: homolog, nameSuffix: -hml e commonAnnotations: { time: plataforma }.
- **O container api usa a tag 1.28-alpine, trocada pelo transformador de imagens** — images: [{ name: nginx, newTag: 1.28-alpine }]. O name é o nome da imagem na base, sem a tag.
- **A variável DEBUG saiu do container api (patch JSON 6902)** — patches: [{ target: { kind: Deployment, name: api }, patch: |- ... }] com - op: remove e path: /spec/template/spec/containers/0/env/0. O target usa o nome da BASE, sem o sufixo.
- **O Deployment ganhou o container auxiliar log, sem perder o api** — Patch de mesclagem estratégica: um Deployment parcial com containers: [{ name: log, image: busybox:1.37, command: [...] }]. A lista de containers é mesclada pelo campo name.

## Antes de gravar
- [ ] `ambiente/cka lab 42` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 42` depois
