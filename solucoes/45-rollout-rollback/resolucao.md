# Resolução do lab 45 — Rolling update e rollback

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 45
- **Duração alvo**: 6 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/45-rollout-rollback/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 45`)

## Abertura (até 20 segundos)

"Resolução do lab 45. Uma atualização com imagem errada travou no meio. Volte à versão boa, ajuste a estratégia e publique uma nova versão sem derrubar nada."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 45`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. O Deployment painel voltou à imagem que funciona, com as 4 réplicas prontas
2. Estratégia RollingUpdate com maxSurge 1 e maxUnavailable 0
3. Nova versão publicada — variável VERSAO=2 no container, rollout concluído
4. Arquivo ~/cka/45/historico.txt com o histórico de revisões

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"Ver o que aconteceu e desfazer. Sem --to-revision, o undo volta para a revisão anterior."

```bash
kubectl -n entregas rollout history deploy/painel
kubectl -n entregas rollout undo deploy/painel
kubectl -n entregas rollout status deploy/painel --timeout=180s
```

### Passo 2

"Estratégia: mudar strategy NÃO cria revisão nova (só mudanças em spec.template criam)."

```bash
kubectl -n entregas patch deploy painel -p '{"spec":{"strategy":{"type":"RollingUpdate","rollingUpdate":{"maxSurge":1,"maxUnavailable":0}}}}'
```

### Passo 3

"Nova versão: qualquer mudança no template do pod dispara um rollout."

```bash
kubectl -n entregas set env deploy/painel VERSAO=2
kubectl -n entregas annotate deploy painel kubernetes.io/change-cause="VERSAO=2" --overwrite
kubectl -n entregas rollout status deploy/painel --timeout=240s
```

### Passo 4

"Histórico."

```bash
kubectl -n entregas rollout history deploy/painel > ~/cka/45/historico.txt
cat ~/cka/45/historico.txt
```

## Conferência

```bash
ambiente/cka verificar 45
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **O Deployment painel voltou à imagem que funciona, com as 4 réplicas prontas** — kubectl -n entregas rollout history deploy/painel e depois rollout undo.
- **Estratégia RollingUpdate com maxSurge 1 e maxUnavailable 0** — kubectl -n entregas patch deploy painel -p '{"spec":{"strategy":{"rollingUpdate":{"maxSurge":1,"maxUnavailable":0}}}}'
- **Nova versão publicada — variável VERSAO=2 no container, rollout concluído** — kubectl -n entregas set env deploy/painel VERSAO=2 e acompanhe com rollout status.
- **Arquivo ~/cka/45/historico.txt com o histórico de revisões** — kubectl -n entregas rollout history deploy/painel > ~/cka/45/historico.txt

## Antes de gravar
- [ ] `ambiente/cka lab 45` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 45` depois
