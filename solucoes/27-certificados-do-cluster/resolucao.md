# Resolução do lab 27 — Certificados do cluster — achar, ler e conferir

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 27
- **Duração alvo**: 6 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/27-certificados-do-cluster/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 27`)

## Abertura (até 20 segundos)

"Resolução do lab 27. Descubra onde estão os certificados do control plane e do kubelet e extraia deles validade, nomes alternativos e emissor."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 27`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. ~/cka/27/validade.txt tem a data de expiração do certificado de servidor do kube-apiserver
2. ~/cka/27/sans.txt tem os nomes alternativos (SAN) desse certificado
3. ~/cka/27/emissor-kubelet.txt tem o emissor do certificado de cliente do kubelet do nó cka-worker
4. ~/cka/27/ca-etcd.txt tem o caminho do arquivo de CA que o etcd usa para validar clientes

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

```bash
d=~/cka/27
MAN=/etc/kubernetes/manifests
```

### Passo 2

"O manifesto do apiserver diz qual é o certificado de servidor. Não decore o caminho."

```bash
crt="$(no "cka-control-plane" sh -c "grep -- '--tls-cert-file=' $MAN/kube-apiserver.yaml" | sed 's/^[^=]*=//' | tr -d ' \r')"
echo "$crt"
```

### Passo 3

"Leio o certificado do nó e passo para o openssl daqui (o nó pode não ter openssl)."

```bash
# dentro do nó cka-control-plane:
cat "$crt" | openssl x509 -noout -enddate > "$d/validade.txt"
```

### Passo 4

"Os nomes alternativos: todo nome ou IP pelo qual o apiserver é chamado precisa estar aqui."

```bash
# dentro do nó cka-control-plane:
cat "$crt" | openssl x509 -noout -ext subjectAltName > "$d/sans.txt"
```

### Passo 5

"O kubelet usa um certificado de CLIENTE para falar com a API. Ele é renovado sozinho e o link kubelet-client-current.pem aponta sempre para o atual."

```bash
# dentro do nó cka-worker:
cat /var/lib/kubelet/pki/kubelet-client-current.pem | openssl x509 -noout -issuer > "$d/emissor-kubelet.txt"
```

### Passo 6

"O etcd tem a própria CA. --trusted-ca-file valida clientes; --peer-trusted-ca-file é entre membros."

```bash
# dentro do nó cka-control-plane:
sh -c "grep -- '--trusted-ca-file=' $MAN/etcd.yaml" | sed 's/^[^=]*=//' | tr -d ' \r' > "$d/ca-etcd.txt"
cat "$d"/*.txt
```

## Conferência

```bash
ambiente/cka verificar 27
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **~/cka/27/validade.txt tem a data de expiração do certificado de servidor do kube-apiserver** — O caminho está no manifesto: grep tls-cert-file /etc/kubernetes/manifests/kube-apiserver.yaml. Depois: openssl x509 -in <arquivo> -noout -enddate
- **~/cka/27/sans.txt tem os nomes alternativos (SAN) desse certificado** — openssl x509 -in <arquivo> -noout -ext subjectAltName (ou -text e procure Subject Alternative Name).
- **~/cka/27/emissor-kubelet.txt tem o emissor do certificado de cliente do kubelet do nó cka-worker** — No nó: openssl x509 -in /var/lib/kubelet/pki/kubelet-client-current.pem -noout -issuer
- **~/cka/27/ca-etcd.txt tem o caminho do arquivo de CA que o etcd usa para validar clientes** — grep trusted-ca-file /etc/kubernetes/manifests/etcd.yaml (o do peer não serve: é o --trusted-ca-file).

## Antes de gravar
- [ ] `ambiente/cka lab 27` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 27` depois
