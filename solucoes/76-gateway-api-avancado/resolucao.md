# Resolução do lab 76 — Gateway API além do básico — peso, cabeçalho e HTTPS

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 76
- **Duração alvo**: 10 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/76-gateway-api-avancado/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 76`)

## Abertura (até 20 segundos)

"Resolução do lab 76. Divida o tráfego entre duas versões, roteie por cabeçalho e acrescente um listener HTTPS a um Gateway que já existe."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 76`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. HTTPRoute canario divide canario.exemplo.local em 80% para loja-v1 e 20% para loja-v2
2. HTTPRoute cabecalho manda para loja-v2 quem envia o cabeçalho x-versao v2, e o resto para loja-v1
3. O Gateway rotas-gw ganhou um listener HTTPS (443) e a HTTPRoute seguro atende https://seguro.exemplo.local

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

```bash
d=~/cka/76
```

### Passo 2

"O certificado vai para um Secret TLS no namespace do Gateway."

```bash
kubectl -n rotas create secret tls rotas-tls --cert="$d/tls.crt" --key="$d/tls.key"
cat <<'YAML' | kubectl -n rotas apply -f -
# 3b) Gateway com dois listeners. O apply substitui a lista inteira: o HTTP precisa continuar nela.
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: rotas-gw
spec:
  gatewayClassName: traefik
  listeners:
    - name: http
      protocol: HTTP
      port: 80
    - name: https
      protocol: HTTPS
      port: 443
      tls:
        mode: Terminate           # o Gateway abre o TLS e fala HTTP com o Service
        certificateRefs:
          - name: rotas-tls
---
# 1) Divisão por peso: dois backends na mesma regra.
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: canario
spec:
  parentRefs: [{ name: rotas-gw }]
  hostnames: ["canario.exemplo.local"]
  rules:
    - backendRefs:
        - { name: loja-v1, port: 80, weight: 80 }
        - { name: loja-v2, port: 80, weight: 20 }
---
# 2) Roteamento por cabeçalho: a regra com match mais específico ganha; a regra sem match é o padrão.
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: cabecalho
spec:
  parentRefs: [{ name: rotas-gw }]
  hostnames: ["loja.exemplo.local"]
  rules:
    - matches:
        - headers:
            - { name: x-versao, value: v2 }
      backendRefs:
        - { name: loja-v2, port: 80 }
    - backendRefs:
        - { name: loja-v1, port: 80 }
---
# 3c) A rota escolhe o listener com sectionName: sem isso, ela se liga a todos os listeners do Gateway.
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: seguro
spec:
  parentRefs: [{ name: rotas-gw, sectionName: https }]
  hostnames: ["seguro.exemplo.local"]
  rules:
    - backendRefs:
        - { name: loja-v1, port: 80 }
YAML
kubectl -n rotas get gateway,httproute
entrada_tls seguro.exemplo.local / "$d/tls.crt"
```

## Conferência

```bash
ambiente/cka verificar 76
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **HTTPRoute canario divide canario.exemplo.local em 80% para loja-v1 e 20% para loja-v2** — Dois backendRefs na mesma regra, cada um com weight: 80 e 20.
- **HTTPRoute cabecalho manda para loja-v2 quem envia o cabeçalho x-versao v2, e o resto para loja-v1** — Duas regras: a primeira com matches: [{ headers: [{ name: x-versao, value: v2 }] }] e backend loja-v2; a segunda sem matches, com loja-v1.
- **O Gateway rotas-gw ganhou um listener HTTPS (443) e a HTTPRoute seguro atende https://seguro.exemplo.local** — Secret tls rotas-tls com os arquivos de ~/cka/76; no Gateway, um segundo listener: name https, protocol HTTPS, port 443, tls: { mode: Terminate, certificateRefs: [{ name: rotas-tls }] }.

## Antes de gravar
- [ ] `ambiente/cka lab 76` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 76` depois
