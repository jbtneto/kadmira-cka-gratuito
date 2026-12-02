# Resolução do lab 34 — Imagens de registro privado — imagePullSecrets

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 34
- **Duração alvo**: 5 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/34-imagens-privadas/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 34`)

## Abertura (até 20 segundos)

"Resolução do lab 34. Uma aplicação não sobe porque a imagem vem de um registro que exige login. Crie a credencial e entregue-a ao Deployment e a uma ServiceAccount."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 34`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Secret registro-cred do tipo docker-registry para registro.exemplo.local, usuário robo
2. O Deployment app usa o Secret para baixar a imagem
3. Pods que usam a ServiceAccount construtor recebem a credencial sem declarar nada

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"O evento do pod mostra o motivo: falha ao baixar a imagem."

```bash
kubectl -n privado describe pod -l app=app | grep -m2 -i "pull" || true
```

### Passo 2

"Secret do tipo docker-registry: o kubectl monta o .dockerconfigjson para você."

```bash
kubectl -n privado create secret docker-registry registro-cred \
  --docker-server=registro.exemplo.local --docker-username=robo --docker-password=s3nh4-do-lab
```

### Passo 3

"imagePullSecrets fica no nível do POD (ao lado de containers). É uma lista de nomes de Secret do MESMO namespace do pod."

```bash
kubectl -n privado patch deployment app -p '{"spec":{"template":{"spec":{"imagePullSecrets":[{"name":"registro-cred"}]}}}}'
```

### Passo 4

"Na ServiceAccount, o campo fica na raiz do objeto. Todo pod novo que usa a conta herda a lista."

```bash
kubectl -n privado patch serviceaccount construtor -p '{"imagePullSecrets":[{"name":"registro-cred"}]}'
kubectl -n privado get deploy app -o jsonpath='{.spec.template.spec.imagePullSecrets}'
```

## Conferência

```bash
ambiente/cka verificar 34
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Secret registro-cred do tipo docker-registry para registro.exemplo.local, usuário robo** — kubectl -n privado create secret docker-registry registro-cred --docker-server=registro.exemplo.local --docker-username=robo --docker-password=s3nh4-do-lab
- **O Deployment app usa o Secret para baixar a imagem** — spec.template.spec.imagePullSecrets: [{ name: registro-cred }]. Fica no nível do pod, ao lado de containers, não dentro do container.
- **Pods que usam a ServiceAccount construtor recebem a credencial sem declarar nada** — kubectl -n privado patch serviceaccount construtor -p '{"imagePullSecrets":[{"name":"registro-cred"}]}'

## Antes de gravar
- [ ] `ambiente/cka lab 34` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 34` depois
