# Lab 74 — Ingress com TLS

**Cenário.** A aplicação `loja` (namespace `seguro`, Service `loja` na porta 80) precisa atender em HTTPS no
endereço `loja.seguro.local`. O certificado e a chave já foram emitidos e estão em `~/cka/74/tls.crt` e
`~/cka/74/tls.key`.

## Tarefas
1. Crie o Secret `loja-tls`, do tipo TLS, com esse certificado e essa chave.
2. Crie o Ingress `loja` (classe `traefik`) para o host `loja.seguro.local`, entregando no Service `loja`,
   com TLS usando o Secret `loja-tls`.
3. Grave em `~/cka/74/validade.txt` a data de expiração do certificado que está **dentro do Secret**.

## Como testar
O controlador atende HTTPS na porta 30843 dos nós:
```bash
ambiente/cka ssh cka-control-plane
curl -sk --resolve loja.seguro.local:30843:127.0.0.1 https://loja.seguro.local:30843/
curl -svk --resolve loja.seguro.local:30843:127.0.0.1 https://loja.seguro.local:30843/ 2>&1 | grep -E 'subject|expire'
```
`--resolve` faz o papel do DNS; `-k` aceita certificado autoassinado.

Corrigir: `ambiente/cka verificar 74`
