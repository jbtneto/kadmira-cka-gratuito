# Resolução do lab 35 — securityContext — usuário, sistema de arquivos e capabilities

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 35
- **Duração alvo**: 6 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/35-security-context/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 35`)

## Abertura (até 20 segundos)

"Resolução do lab 35. Crie três pods com restrições diferentes — um sem root, um com a raiz somente leitura e um com uma única capability."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 35`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Pod sem-root roda como usuário 1000, grupo 3000, e os arquivos do volume pertencem ao grupo 2000
2. Pod imutavel não consegue escrever na raiz, mas escreve em /tmp
3. Pod rede tem só a capability NET_ADMIN e não pode ganhar privilégios

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

```bash
cat <<YAML | kubectl -n restrito apply -f -
# 1) Usuário e grupo podem ficar no pod (valem para todos os containers) ou no container.
#    fsGroup só existe no pod: muda o grupo dos arquivos dos volumes e entra como grupo suplementar.
apiVersion: v1
kind: Pod
metadata: { name: sem-root }
spec:
  securityContext: { runAsUser: 1000, runAsGroup: 3000, fsGroup: 2000 }
  containers:
    - name: app
      image: $IMG_BUSYBOX
      command: [sleep, "360000"]
      volumeMounts: [{ name: dados, mountPath: /dados }]
  volumes:
    - { name: dados, emptyDir: {} }
---
# 2) Raiz somente leitura é do container. O que a aplicação precisa escrever vai para um volume.
apiVersion: v1
kind: Pod
metadata: { name: imutavel }
spec:
  containers:
    - name: app
      image: $IMG_BUSYBOX
      command: [sleep, "360000"]
      securityContext: { readOnlyRootFilesystem: true }
      volumeMounts: [{ name: tmp, mountPath: /tmp }]
  volumes:
    - { name: tmp, emptyDir: {} }
---
# 3) capabilities só existe no container. Primeiro tira tudo, depois devolve só o necessário.
apiVersion: v1
kind: Pod
metadata: { name: rede }
spec:
  containers:
    - name: app
      image: $IMG_BUSYBOX
      command: [sleep, "360000"]
      securityContext:
        allowPrivilegeEscalation: false
        capabilities: { drop: [ALL], add: [NET_ADMIN] }
YAML
kubectl -n restrito wait --for=condition=Ready pod --all --timeout=120s
kubectl -n restrito exec sem-root -- id
```

## Conferência

```bash
ambiente/cka verificar 35
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Pod sem-root roda como usuário 1000, grupo 3000, e os arquivos do volume pertencem ao grupo 2000** — No nível do pod: securityContext: { runAsUser: 1000, runAsGroup: 3000, fsGroup: 2000 }. fsGroup só existe no nível do pod.
- **Pod imutavel não consegue escrever na raiz, mas escreve em /tmp** — No container: securityContext: { readOnlyRootFilesystem: true }, mais um volume emptyDir montado em /tmp.
- **Pod rede tem só a capability NET_ADMIN e não pode ganhar privilégios** — No container: securityContext: { allowPrivilegeEscalation: false, capabilities: { drop: [ALL], add: [NET_ADMIN] } }. capabilities só existe no nível do container.

## Antes de gravar
- [ ] `ambiente/cka lab 35` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 35` depois
