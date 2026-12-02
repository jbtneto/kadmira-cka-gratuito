# Lab 72 — Ingress

**Cenário.** O cluster tem um controlador de Ingress (Traefik, classe `traefik`). No namespace `vitrine` há duas
aplicações, `loja` e `blog`, cada uma com seu Service na porta 80. Elas respondem o próprio nome.

## Tarefas
1. Crie o Ingress `site`, classe `traefik`, que entregue o host `loja.exemplo.local` na aplicação `loja`.
2. No mesmo Ingress, faça o caminho `/blog` (e tudo abaixo dele) ir para a aplicação `blog`.
3. O Ingress `legado` (host `legado.exemplo.local`) só devolve 404. Ele deveria entregar na `loja`. Conserte.

## Como testar
O controlador está exposto na porta 30880 de todos os nós:
```bash
ambiente/cka ssh cka-control-plane
curl -s -H 'Host: loja.exemplo.local' http://localhost:30880/
curl -s -H 'Host: loja.exemplo.local' http://localhost:30880/blog
curl -si -H 'Host: legado.exemplo.local' http://localhost:30880/ | head -1
```
O cabeçalho `Host` substitui o DNS: é assim que se testa Ingress sem registrar domínio.

Corrigir: `ambiente/cka verificar 72`
