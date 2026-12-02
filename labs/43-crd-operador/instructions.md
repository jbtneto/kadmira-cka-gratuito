# Lab 43 — CRDs e operadores

**Cenário.** O cluster tem o **cert-manager** instalado: um operador que emite certificados TLS. Você nunca
usou. A prova espera que você se vire com o que o próprio cluster informa.

**Onde:** namespace `site`. Arquivos em `~/cka/43/`.

## Tarefas
1. Grave em `~/cka/43/crds.txt` a lista dos CRDs do grupo `cert-manager.io`.
2. Grave em `~/cka/43/subject.txt` a documentação do campo `spec.subject` do recurso `Certificate`.
3. Crie um `ClusterIssuer` chamado `interno`, do tipo autoassinado (`selfSigned`).
4. No namespace `site`, crie um `Certificate` chamado `site-tls` para o nome `site.exemplo.local`,
   emitido pelo `interno`, gravando o resultado no Secret `site-tls`.

## Comandos para se orientar
```bash
kubectl get crd
kubectl api-resources --api-group=cert-manager.io
kubectl explain certificate.spec --recursive | head -40
kubectl -n cert-manager get pods
kubectl -n site describe certificate site-tls        # eventos mostram o operador trabalhando
```

Corrigir: `ambiente/cka verificar 43`
