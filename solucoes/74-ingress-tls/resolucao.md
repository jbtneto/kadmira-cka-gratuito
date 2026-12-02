# Resolução do lab 74 — Ingress com TLS

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 74
- **Duração alvo**: 6 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/74-ingress-tls/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 74`)

## Abertura (até 20 segundos)

"Resolução do lab 74. Guarde um certificado num Secret, publique uma aplicação em HTTPS pelo Ingress e leia a validade do certificado."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 74`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Secret loja-tls, do tipo TLS, com o certificado e a chave fornecidos
2. Ingress loja atende https://loja.seguro.local com esse certificado
3. Arquivo ~/cka/74/validade.txt com a data de expiração do certificado guardado no Secret

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

```bash
d=~/cka/74
```

### Passo 2

"Secret do tipo TLS: tem sempre as chaves tls.crt e tls.key. O comando valida que os dois combinam."

```bash
kubectl -n seguro create secret tls loja-tls --cert="$d/tls.crt" --key="$d/tls.key"
```

### Passo 3

"No create ingress, ',tls=<secret>' no fim da regra escreve a seção spec.tls com o host e o Secret. O Secret precisa estar no mesmo namespace do Ingress."

```bash
kubectl -n seguro create ingress loja --class=traefik --rule='loja.seguro.local/*=loja:80,tls=loja-tls'
kubectl -n seguro get ingress loja -o jsonpath='{.spec.tls}'; echo
```

### Passo 4

"O certificado dentro do Secret está em base64. Decodifica e pergunta a validade ao openssl."

```bash
kubectl -n seguro get secret loja-tls -o jsonpath='{.data.tls\.crt}' | base64 -d | openssl x509 -noout -enddate > "$d/validade.txt"
cat "$d/validade.txt"
entrada_tls loja.seguro.local / "$d/tls.crt"
```

## Conferência

```bash
ambiente/cka verificar 74
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Secret loja-tls, do tipo TLS, com o certificado e a chave fornecidos** — kubectl -n seguro create secret tls loja-tls --cert=$HOME/cka/74/tls.crt --key=$HOME/cka/74/tls.key
- **Ingress loja atende https://loja.seguro.local com esse certificado** — kubectl -n seguro create ingress loja --class=traefik --rule='loja.seguro.local/*=loja:80,tls=loja-tls'
- **Arquivo ~/cka/74/validade.txt com a data de expiração do certificado guardado no Secret** — kubectl -n seguro get secret loja-tls -o jsonpath='{.data.tls\.crt}' | base64 -d | openssl x509 -noout -enddate

## Antes de gravar
- [ ] `ambiente/cka lab 74` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 74` depois
