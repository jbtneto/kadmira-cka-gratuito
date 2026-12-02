# Resolução do lab 46 — Comando, argumentos e variáveis de ambiente

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 46
- **Duração alvo**: 6 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/46-comandos-e-variaveis/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 46`)

## Abertura (até 20 segundos)

"Resolução do lab 46. Defina o que o container executa e de onde vêm as variáveis dele — valor fixo, dados do próprio pod e um comando com defeito para consertar."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 46`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Pod eco executa echo com os argumentos "ambiente:" e o valor da variável AMBIENTE (producao)
2. O Deployment relogio tem 1 réplica pronta
3. Pod infos tem as variáveis NO (nome do nó) e MEU_IP (IP do pod) vindas do próprio pod

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

```bash
cat <<YAML | kubectl -n config apply -f -
# 1) command substitui o ENTRYPOINT da imagem; args substitui o CMD.
#    \$(AMBIENTE) é expandido pelo Kubernetes com o valor da variável do container. Não precisa de shell.
apiVersion: v1
kind: Pod
metadata: { name: eco }
spec:
  restartPolicy: Never
  containers:
    - name: eco
      image: $IMG_BUSYBOX
      command: [echo]
      args: ["ambiente:", "\$(AMBIENTE)"]
      env:
        - { name: AMBIENTE, value: producao }
---
# 3) fieldRef lê campos do próprio pod (downward API).
apiVersion: v1
kind: Pod
metadata: { name: infos }
spec:
  containers:
    - name: infos
      image: $IMG_BUSYBOX
      command: [sleep, "360000"]
      env:
        - name: "NO"
          valueFrom: { fieldRef: { fieldPath: spec.nodeName } }
        - name: MEU_IP
          valueFrom: { fieldRef: { fieldPath: status.podIP } }
YAML
```

> Este bloco saiu do script com aspas e barras de escape. Na gravação, digite os comandos
> equivalentes um a um, como no roteiro da aula 46.

### Passo 2

"O evento diz: exec: 'sleeep': executable file not found. Erro de digitação no comando."

```bash
kubectl -n config describe pod -l app=relogio | grep -m1 -i "not found" || true
kubectl -n config patch deployment relogio --type=json -p='[{"op":"replace","path":"/spec/template/spec/containers/0/command","value":["sleep","360000"]}]'
kubectl -n config rollout status deploy/relogio --timeout=120s
kubectl -n config wait --for=condition=Ready pod/infos --timeout=120s
kubectl -n config logs eco
```

## Conferência

```bash
ambiente/cka verificar 46
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Pod eco executa echo com os argumentos "ambiente:" e o valor da variável AMBIENTE (producao)** — command: [echo], args: ["ambiente:", "$(AMBIENTE)"] e env AMBIENTE=producao. A sintaxe $(VAR) é expandida pelo Kubernetes, sem shell.
- **O Deployment relogio tem 1 réplica pronta** — kubectl -n config describe pod -l app=relogio mostra o erro de StartContainer: o executável não existe. Corrija command no Deployment.
- **Pod infos tem as variáveis NO (nome do nó) e MEU_IP (IP do pod) vindas do próprio pod** — env com valueFrom.fieldRef.fieldPath: spec.nodeName e status.podIP.

## Antes de gravar
- [ ] `ambiente/cka lab 46` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 46` depois
