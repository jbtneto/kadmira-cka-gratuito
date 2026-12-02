# Lab 28 — Certificados, usuários e kubeconfig

**Cenário.** A Bia entrou no time. Ela gerou uma chave privada e um pedido de certificado e mandou para você:
`~/cka/28/bia.key` e `~/cka/28/bia.csr` (CN=bia, O=devs). Ela precisa ver os pods do namespace `projetos`.

## Tarefas
1. Crie um **CertificateSigningRequest** chamado `bia` a partir do arquivo `bia.csr`, aprove e salve o
   certificado emitido em `~/cka/28/bia.crt`.
2. Monte o arquivo `~/cka/28/bia.kubeconfig` com: o cluster atual, a usuária `bia` (certificado e chave) e o
   contexto `bia@cka`, com o namespace padrão `projetos`. Esse contexto deve ser o atual do arquivo.
3. Dê à usuária `bia` permissão de **leitura de pods** no namespace `projetos`, e nada mais.

## Como conferir
```bash
kubectl --kubeconfig ~/cka/28/bia.kubeconfig get pods      # deve listar o pod da vitrine
kubectl --kubeconfig ~/cka/28/bia.kubeconfig get nodes     # deve ser negado (Forbidden)
```

## Para se orientar
- Documentação: "Certificates and Certificate Signing Requests" (tem o YAML do CSR e o comando de base64).
- `kubectl config view --raw` mostra o endereço da API e a CA do seu kubeconfig atual.
- `kubectl config --help` lista os subcomandos `set-cluster`, `set-credentials`, `set-context`, `use-context`.

Corrigir: `ambiente/cka verificar 28`
