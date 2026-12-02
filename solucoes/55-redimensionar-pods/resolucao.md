# Resolução do lab 55 — Redimensionar um pod sem recriá-lo

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 55
- **Duração alvo**: 5 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/55-redimensionar-pods/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 55`)

## Abertura (até 20 segundos)

"Resolução do lab 55. Aumente CPU e memória de pods que estão rodando, sem apagar nenhum, e veja a diferença que a política de redimensionamento faz."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 55`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. O pod api (o mesmo, sem recriar nem reiniciar) passa a ter 200m de CPU pedida e 400m de limite
2. O pod cache (o mesmo) passa a ter limite de memória de 128Mi, e o container reiniciou uma vez

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"kubectl edit pod recusaria: resources de pod vivo só muda pelo sub-recurso resize."

```bash
kubectl -n tamanho patch pod api --subresource resize --patch \
  '{"spec":{"containers":[{"name":"api","resources":{"requests":{"cpu":"200m"},"limits":{"cpu":"400m"}}}]}}'
```

### Passo 2

"spec mostra o desejado; status.containerStatuses[].resources mostra o que o kubelet já aplicou."

```bash
kubectl -n tamanho get pod api -o jsonpath='{.status.containerStatuses[0].resources}{"\n"}'
```

### Passo 3

"O pod cache declara resizePolicy RestartContainer para memória: o kubelet reinicia o CONTAINER para aplicar. O pod continua o mesmo (mesmo UID, mesmo IP); só a coluna RESTARTS sobe."

```bash
kubectl -n tamanho get pod cache -o jsonpath='{.spec.containers[0].resizePolicy}{"\n"}'
kubectl -n tamanho patch pod cache --subresource resize --patch \
  '{"spec":{"containers":[{"name":"cache","resources":{"limits":{"memory":"128Mi"}}}]}}'
kubectl -n tamanho get pods
```

## Conferência

```bash
ambiente/cka verificar 55
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **O pod api (o mesmo, sem recriar nem reiniciar) passa a ter 200m de CPU pedida e 400m de limite** — kubectl -n tamanho patch pod api --subresource resize --patch '{"spec":{"containers":[{"name":"api","resources":{"requests":{"cpu":"200m"},"limits":{"cpu":"400m"}}}]}}'
- **O pod cache (o mesmo) passa a ter limite de memória de 128Mi, e o container reiniciou uma vez** — O mesmo comando, com limits.memory. Este pod tem resizePolicy RestartContainer para memória: o container reinicia, o pod não é recriado.

## Antes de gravar
- [ ] `ambiente/cka lab 55` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 55` depois
