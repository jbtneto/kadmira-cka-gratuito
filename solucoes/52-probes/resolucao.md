# Resolução do lab 52 — Probes — readiness, liveness e startup

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 52
- **Duração alvo**: 5 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/52-probes/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 52`)

## Abertura (até 20 segundos)

"Resolução do lab 52. Dê probes a um Deployment que não tem nenhuma e conserte outro que reinicia sem parar por causa de uma liveness mal apontada."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 52`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. O Deployment atendimento tem readiness e liveness HTTP em / na porta 80, com 3 réplicas prontas
2. O Deployment faturamento parou de reiniciar e está Ready

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"Probes. Readiness tira o pod do Service enquanto falha; liveness reinicia o container."

```bash
kubectl -n central patch deploy atendimento --type=strategic -p '
spec:
  template:
    spec:
      containers:
        - name: nginx
          readinessProbe:
            httpGet: { path: /, port: 80 }
            periodSeconds: 5
          livenessProbe:
            httpGet: { path: /, port: 80 }
            initialDelaySeconds: 5
            periodSeconds: 10
'
kubectl -n central rollout status deploy/atendimento --timeout=180s
```

### Passo 2

"A liveness procura /tmp/vivo, mas a aplicação cria /tmp/pronto. A aplicação está saudável; a pergunta é que está errada. Corrige o caminho, mantendo a probe."

```bash
kubectl -n central patch deploy faturamento --type=json \
  -p='[{"op":"replace","path":"/spec/template/spec/containers/0/livenessProbe/exec/command","value":["cat","/tmp/pronto"]}]'
kubectl -n central rollout status deploy/faturamento --timeout=120s
```

## Conferência

```bash
ambiente/cka verificar 52
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **O Deployment atendimento tem readiness e liveness HTTP em / na porta 80, com 3 réplicas prontas** — kubectl -n central edit deploy atendimento e acrescente readinessProbe e livenessProbe com httpGet: { path: /, port: 80 }.
- **O Deployment faturamento parou de reiniciar e está Ready** — kubectl -n central describe pod -l app=faturamento: a liveness testa um arquivo que o container nunca cria. Ajuste a probe para algo que a aplicação de fato faz.

## Antes de gravar
- [ ] `ambiente/cka lab 52` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 52` depois
