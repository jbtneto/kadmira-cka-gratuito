# Resolução do lab 82 — Logs, eventos e consumo de recursos

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 82
- **Duração alvo**: 6 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/82-logs-monitoramento/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 82`)

## Abertura (até 20 segundos)

"Resolução do lab 82. Ache o pod que mais gasta CPU, extraia erros do container certo, recupere o log de um container que já morreu e liste os avisos do namespace."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 82`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Arquivo ~/cka/82/mais-cpu.txt com o nome do pod app=carga que mais consome CPU
2. Arquivo ~/cka/82/erros.txt só com as linhas de ERRO do container auditoria do pod duplo
3. Arquivo ~/cka/82/motivo.txt com o log da execução anterior do pod caiu
4. Arquivo ~/cka/82/avisos.txt com os eventos do tipo Warning do namespace

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

```bash
d=~/cka/82
```

### Passo 2

"top depende do metrics-server. --sort-by ordena do maior para o menor; a primeira coluna é o nome."

```bash
kubectl -n observa top pods -l app=carga --sort-by=cpu --no-headers | head -1 | awk '{print $1}' > "$d/mais-cpu.txt"
```

### Passo 3

"Pod com mais de um container: sem -c o kubectl escolhe um (ou reclama). Diga qual."

```bash
kubectl -n observa logs duplo -c auditoria | grep ERRO > "$d/erros.txt"
```

### Passo 4

"O container atual acabou de nascer. O motivo da queda está no log do container ANTERIOR. Se o comando cair bem na hora em que o container está sendo recriado, a saída pode vir vazia: repita."

```bash
for _ in 1 2 3 4 5 6 7 8 9 10; do
  kubectl -n observa logs caiu --previous > "$d/motivo.txt" 2>/dev/null && grep -q motivo "$d/motivo.txt" && break
done
```

### Passo 5

"Eventos filtrados por tipo. Eles somem depois de uma hora: olhe cedo."

```bash
kubectl -n observa get events --field-selector type=Warning --sort-by=.lastTimestamp > "$d/avisos.txt"
cat "$d"/*.txt | head -20
```

## Conferência

```bash
ambiente/cka verificar 82
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Arquivo ~/cka/82/mais-cpu.txt com o nome do pod app=carga que mais consome CPU** — kubectl -n observa top pods -l app=carga --sort-by=cpu --no-headers | head -1
- **Arquivo ~/cka/82/erros.txt só com as linhas de ERRO do container auditoria do pod duplo** — kubectl -n observa logs duplo -c auditoria | grep ERRO > ~/cka/82/erros.txt
- **Arquivo ~/cka/82/motivo.txt com o log da execução anterior do pod caiu** — kubectl -n observa logs caiu --previous (se vier vazio, o container estava sendo recriado: rode de novo)
- **Arquivo ~/cka/82/avisos.txt com os eventos do tipo Warning do namespace** — kubectl -n observa get events --field-selector type=Warning --sort-by=.lastTimestamp

## Antes de gravar
- [ ] `ambiente/cka lab 82` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 82` depois
