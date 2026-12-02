# Resolução do lab 77 — Volumes — emptyDir, hostPath e volumes de configuração

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 77
- **Duração alvo**: 6 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/77-volumes/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 77`)

## Abertura (até 20 segundos)

"Resolução do lab 77. Compartilhe arquivos entre dois containers, crie um volume em memória, leia arquivos do nó e destrave um pod que espera um volume que não existe."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 77`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Pod duo — o container escritor grava e o container leitor (nginx) serve o mesmo arquivo, só para leitura
2. Pod cache com um emptyDir em memória, limitado a 64Mi, montado em /cache
3. Pod logs-no, no primeiro worker, enxerga /var/log do nó em /host-logs, só para leitura
4. O pod projetado saiu de ContainerCreating

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

```bash
cat <<YAML | kubectl -n oficina apply -f -
# 1) emptyDir: nasce vazio com o pod e é visto por todos os containers que o montarem.
apiVersion: v1
kind: Pod
metadata:
  name: duo
spec:
  terminationGracePeriodSeconds: 2
  containers:
    - name: escritor
      image: busybox:1.37
      command: ["sh", "-c", "while true; do date > /dados/hora.txt; sleep 2; done"]
      volumeMounts:
        - { name: troca, mountPath: /dados }
    - name: leitor
      image: nginx:1.27-alpine
      volumeMounts:
        - { name: troca, mountPath: /usr/share/nginx/html, readOnly: true }
  volumes:
    - name: troca
      emptyDir: {}
---
# 2) medium: Memory usa a memória RAM (tmpfs) e conta no limite de memória do pod.
apiVersion: v1
kind: Pod
metadata:
  name: cache
spec:
  terminationGracePeriodSeconds: 2
  containers:
    - name: cache
      image: busybox:1.37
      command: ["sleep", "360000"]
      volumeMounts:
        - { name: cache, mountPath: /cache }
  volumes:
    - name: cache
      emptyDir: { medium: Memory, sizeLimit: 64Mi }
---
# 3) hostPath: um diretório do disco do nó. Sempre que der, somente leitura.
apiVersion: v1
kind: Pod
metadata:
  name: logs-no
spec:
  nodeName: $W1
  terminationGracePeriodSeconds: 2
  containers:
    - name: logs
      image: busybox:1.37
      command: ["sleep", "360000"]
      volumeMounts:
        - { name: logs, mountPath: /host-logs, readOnly: true }
  volumes:
    - name: logs
      hostPath: { path: /var/log, type: Directory }
YAML
```

### Passo 2

"FailedMount: configmap 'tema' not found. O kubelet tenta de novo sozinho quando o ConfigMap aparece."

```bash
kubectl -n oficina describe pod projetado | grep -i failedmount | tail -1 || true
kubectl -n oficina create configmap tema --from-literal=cor=azul
kubectl -n oficina wait --for=condition=Ready pod/duo pod/cache pod/logs-no --timeout=180s
kubectl -n oficina wait --for=condition=Ready pod/projetado --timeout=240s
```

## Conferência

```bash
ambiente/cka verificar 77
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Pod duo — o container escritor grava e o container leitor (nginx) serve o mesmo arquivo, só para leitura** — Um emptyDir montado nos dois containers: em /dados no escritor e em /usr/share/nginx/html no leitor, com readOnly: true no leitor.
- **Pod cache com um emptyDir em memória, limitado a 64Mi, montado em /cache** — emptyDir: { medium: Memory, sizeLimit: 64Mi }
- **Pod logs-no, no primeiro worker, enxerga /var/log do nó em /host-logs, só para leitura** — hostPath: { path: /var/log, type: Directory }, readOnly: true no volumeMount e nodeName (ou nodeSelector) para o nó.
- **O pod projetado saiu de ContainerCreating** — kubectl -n oficina describe pod projetado | tail -4: FailedMount, configmap tema not found. Crie o ConfigMap tema com a chave cor.

## Antes de gravar
- [ ] `ambiente/cka lab 77` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 77` depois
