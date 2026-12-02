# Lab 76 — Gateway API além do básico

**Cenário.** No namespace `rotas` rodam duas versões da loja, `loja-v1` e `loja-v2` (Services na porta 80; cada
uma responde o próprio nome). Já existe o Gateway `rotas-gw`, com um listener HTTP na porta 80.

## Tarefas
1. Crie a HTTPRoute `canario` para o host `canario.exemplo.local`, mandando **80%** do tráfego para `loja-v1`
   e **20%** para `loja-v2`.
2. Crie a HTTPRoute `cabecalho` para o host `loja.exemplo.local`: requisições com o cabeçalho
   `x-versao: v2` vão para `loja-v2`; todas as outras, para `loja-v1`.
3. Publique em HTTPS: crie o Secret TLS `rotas-tls` com `~/cka/76/tls.crt` e `~/cka/76/tls.key`, acrescente ao
   Gateway `rotas-gw` um listener **HTTPS na porta 443** que use esse Secret (sem remover o HTTP), e crie a
   HTTPRoute `seguro` para o host `seguro.exemplo.local`, entregando em `loja-v1`.

## Como testar (de dentro de um nó)
```bash
for i in $(seq 1 20); do curl -s -H 'Host: canario.exemplo.local' http://localhost:30880/; done | sort | uniq -c
curl -s -H 'Host: loja.exemplo.local' -H 'x-versao: v2' http://localhost:30880/
curl -sk --resolve seguro.exemplo.local:30843:127.0.0.1 https://seguro.exemplo.local:30843/
```
Documentação: gateway-api.sigs.k8s.io → Guides → "HTTP traffic splitting", "HTTP header matching" e "TLS".

Corrigir: `ambiente/cka verificar 76`
