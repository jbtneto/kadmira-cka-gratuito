# Resolução do lab 13 — Extrair dados — jsonpath, custom-columns, ordenação e filtros

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 13
- **Duração alvo**: 6 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/13-jsonpath/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 13`)

## Abertura (até 20 segundos)

"Resolução do lab 13. Cinco perguntas sobre o cluster cuja resposta precisa ir para um arquivo, no formato pedido."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 13`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. imagens.txt — imagens usadas pelos pods de inventario, sem repetição, em ordem alfabética
2. pods-por-no.txt — uma linha por pod de inventario, com o nome do pod e o nome do nó
3. mais-antigo.txt — só o nome do pod mais antigo de inventario
4. ips-nos.txt — o IP interno de cada nó, um por linha
5. nao-rodando.txt — nomes dos pods de inventario que não estão na fase Running

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

```bash
d=~/cka/13
```

### Passo 2

"Dois níveis de lista (pods e containers): dois range. sort -u tira as repetições."

```bash
kubectl -n inventario get pods -o jsonpath='{range .items[*]}{range .spec.containers[*]}{.image}{"\n"}{end}{end}' | sort -u > "$d/imagens.txt"
```

### Passo 3

"custom-columns monta a tabela; --no-headers tira o cabeçalho."

```bash
kubectl -n inventario get pods --no-headers -o custom-columns=POD:.metadata.name,NO:.spec.nodeName > "$d/pods-por-no.txt"
```

### Passo 4

"--sort-by ordena do menor para o maior: o mais antigo é o primeiro."

```bash
kubectl -n inventario get pods --sort-by=.metadata.creationTimestamp --no-headers -o custom-columns=:.metadata.name | head -1 > "$d/mais-antigo.txt"
```

### Passo 5

"Filtro dentro do jsonpath: ?(@.campo=='valor') escolhe itens de uma lista."

```bash
kubectl get nodes -o jsonpath='{range .items[*]}{.status.addresses[?(@.type=="InternalIP")].address}{"\n"}{end}' > "$d/ips-nos.txt"
```

### Passo 6

"field-selector filtra no servidor por alguns campos (status.phase, metadata.name, spec.nodeName...)."

```bash
kubectl -n inventario get pods --field-selector=status.phase!=Running --no-headers -o custom-columns=:.metadata.name > "$d/nao-rodando.txt"
head "$d"/*.txt
```

## Conferência

```bash
ambiente/cka verificar 13
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **imagens.txt — imagens usadas pelos pods de inventario, sem repetição, em ordem alfabética** — kubectl -n inventario get pods -o jsonpath='{range .items[*]}{.spec.containers[*].image}{"\n"}{end}' | tr ' ' '\n' | sort -u
- **pods-por-no.txt — uma linha por pod de inventario, com o nome do pod e o nome do nó** — kubectl -n inventario get pods --no-headers -o custom-columns=POD:.metadata.name,NO:.spec.nodeName
- **mais-antigo.txt — só o nome do pod mais antigo de inventario** — kubectl -n inventario get pods --sort-by=.metadata.creationTimestamp --no-headers | head -1
- **ips-nos.txt — o IP interno de cada nó, um por linha** — jsonpath com filtro: {.status.addresses[?(@.type=="InternalIP")].address}
- **nao-rodando.txt — nomes dos pods de inventario que não estão na fase Running** — kubectl -n inventario get pods --field-selector=status.phase!=Running

## Antes de gravar
- [ ] `ambiente/cka lab 13` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 13` depois
