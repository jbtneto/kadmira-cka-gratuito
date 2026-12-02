# Resolução do lab 72 — Ingress — rotear por host e por caminho

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 72
- **Duração alvo**: 8 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/72-ingress/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 72`)

## Abertura (até 20 segundos)

"Resolução do lab 72. Publique duas aplicações atrás de um Ingress com regras de host e de caminho, e conserte um Ingress que só devolve 404."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 72`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Ingress site entrega loja.exemplo.local na aplicação loja
2. O caminho /blog de loja.exemplo.local vai para a aplicação blog
3. O Ingress legado responde em legado.exemplo.local

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"kubectl create ingress escreve o YAML por você. O * no fim do caminho vira pathType: Prefix. A regra mais específica (/blog) ganha da mais genérica (/), não importa a ordem."

```bash
kubectl -n vitrine create ingress site --class=traefik \
  --rule='loja.exemplo.local/*=loja:80' \
  --rule='loja.exemplo.local/blog*=blog:80'
```

### Passo 2

"Dois defeitos: a classe 'nginx' não existe neste cluster (nenhum controlador adota o Ingress) e o Service loja escuta na 80, não na 8080."

```bash
kubectl get ingressclass
kubectl -n vitrine patch ingress legado --type=json -p='[
  {"op":"replace","path":"/spec/ingressClassName","value":"traefik"},
  {"op":"replace","path":"/spec/rules/0/http/paths/0/backend/service/port/number","value":80}]'
entrada loja.exemplo.local /
entrada loja.exemplo.local /blog
entrada legado.exemplo.local /
```

## Conferência

```bash
ambiente/cka verificar 72
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Ingress site entrega loja.exemplo.local na aplicação loja** — kubectl -n vitrine create ingress site --class=traefik --rule='loja.exemplo.local/*=loja:80'
- **O caminho /blog de loja.exemplo.local vai para a aplicação blog** — Uma segunda regra no mesmo host: --rule='loja.exemplo.local/blog*=blog:80' (pathType Prefix).
- **O Ingress legado responde em legado.exemplo.local** — kubectl get ingressclass e kubectl -n vitrine describe ingress legado: confira a classe e a porta do Service de destino.

## Antes de gravar
- [ ] `ambiente/cka lab 72` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 72` depois
