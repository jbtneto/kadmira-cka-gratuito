# Resolução do lab 40 — Kustomize — uma base, um overlay de produção

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 40
- **Duração alvo**: 8 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/40-kustomize/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 40`)

## Abertura (até 20 segundos)

"Resolução do lab 40. Escreva um overlay que muda namespace, prefixo, réplicas, limites e configuração sem tocar nos arquivos da base."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 40`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Overlay em ~/cka/40/overlays/producao que constrói sem erro, com a base intacta
2. Deployment prod-web em producao com 3 réplicas prontas e o label ambiente=producao
3. O container web tem limite de memória de 128Mi, vindo de um patch
4. ConfigMap gerado com MODO=producao, usado pelo Deployment

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

```bash
ov=~/cka/40/overlays/producao
cat > "$ov/kustomization.yaml" <<'YAML'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
resources:
  - ../../base            # o overlay aponta para a base; nunca o contrário
namespace: producao
namePrefix: prod-
labels:
  - pairs:
      ambiente: producao
    includeSelectors: false   # label só em metadata; mexer em selector de Deployment existente dá erro
replicas:
  - name: web                 # nome ANTES do prefixo
    count: 3
patches:
  - target: { kind: Deployment, name: web }
    patch: |-
      apiVersion: apps/v1
      kind: Deployment
      metadata:
        name: web
      spec:
        template:
          spec:
            containers:
              - name: web     # a lista de containers é casada pelo nome
                resources:
                  limits:
                    memory: 128Mi
configMapGenerator:
  - name: app-config
    behavior: merge           # junta com o gerador da base em vez de criar outro
    literals:
      - MODO=producao
YAML
```

### Passo 2

"Sempre olhe o resultado antes de aplicar."

```bash
kubectl kustomize "$ov" | head -40
kubectl apply -k "$ov"
kubectl -n producao rollout status deploy/prod-web --timeout=120s
```

## Conferência

```bash
ambiente/cka verificar 40
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Overlay em ~/cka/40/overlays/producao que constrói sem erro, com a base intacta** — O kustomization.yaml do overlay começa com resources: [../../base]. Teste com kubectl kustomize ~/cka/40/overlays/producao.
- **Deployment prod-web em producao com 3 réplicas prontas e o label ambiente=producao** — namespace, namePrefix, replicas (name: web, count: 3) e labels (pairs + includeSelectors: false) resolvem. Aplique com kubectl apply -k.
- **O container web tem limite de memória de 128Mi, vindo de um patch** — patches: com target kind Deployment name web e um patch que define resources.limits.memory.
- **ConfigMap gerado com MODO=producao, usado pelo Deployment** — configMapGenerator com behavior: merge sobre o app-config da base (literals: [MODO=producao]).

## Antes de gravar
- [ ] `ambiente/cka lab 40` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 40` depois
