# Lab 75 — Gateway API

**Cenário.** O namespace `portal` publica duas aplicações com o Ingress `portal`:
`portal.exemplo.local/` vai para a `loja` e `portal.exemplo.local/blog` vai para o `blog`.
A empresa está migrando para a Gateway API. O controlador (Traefik) já entende os dois.

## Tarefas
1. Crie o Gateway `portal-gw` usando a GatewayClass disponível no cluster, com um listener HTTP na porta 80.
2. Crie a HTTPRoute `portal-rota`, ligada ao `portal-gw`, para o hostname `portal.exemplo.local`,
   com as mesmas duas regras do Ingress.
3. Confirme que a rota funciona e **apague o Ingress** `portal`.

## Para se orientar
```bash
kubectl get gatewayclass
kubectl -n portal get ingress portal -o yaml
kubectl explain httproute.spec.rules --recursive | head -60
kubectl -n portal get gateway,httproute
kubectl -n portal describe httproute portal-rota     # condições Accepted e ResolvedRefs
```
Teste, de dentro de um nó: `curl -s -H 'Host: portal.exemplo.local' http://localhost:30880/blog`

> Não existe `kubectl create gateway` nem `kubectl create httproute`. Na prova, copie o exemplo da
> documentação (gateway-api.sigs.k8s.io ou kubernetes.io) e adapte.

Corrigir: `ambiente/cka verificar 75`
