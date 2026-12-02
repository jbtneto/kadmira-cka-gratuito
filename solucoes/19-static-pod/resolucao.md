# Resolução do lab 19 — Static pods — o que o kubelet sobe sozinho

- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)
- **Aula**: 19
- **Duração alvo**: 6 minutos
- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível
- **Comandos**: os de `solucoes/19-static-pod/solucao.sh`, que passa no teste automático (`ambiente/testar-labs.sh 19`)

## Abertura (até 20 segundos)

"Resolução do lab 19. Crie um static pod num worker, remova outro que alguém deixou para trás e descubra onde o kubelet procura os manifestos."

"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab 19`. A resolução vale mais depois de uma tentativa."

## O que será resolvido

1. Static pod vigia rodando no primeiro worker (aparece como vigia-<nome do nó>)
2. O pod intruso não existe mais no segundo worker
3. Arquivo ~/cka/19/static-path.txt com o diretório de static pods configurado no kubelet

## Passo a passo

As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;
linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.

### Passo 1

"Primeiro descubra onde o kubelet procura: não presuma /etc/kubernetes/manifests, confira. (na prova: ssh no nó e grep no arquivo de configuração do kubelet)"

```bash
# dentro do nó cka-worker:
sed -n 's/^staticPodPath: *//p' /var/lib/kubelet/config.yaml > ~/cka/19/static-path.txt
dir="$(cat ~/cka/19/static-path.txt)"
```

### Passo 2

"Gere o YAML com dry-run e grave o arquivo dentro do nó. O kubelet percebe sozinho, sem restart."

```bash
kubectl run vigia --image=busybox:1.37 --dry-run=client -o yaml --command -- sleep 3600 |
  # dentro do nó cka-worker:
  sh -c "cat > $dir/vigia.yaml"
```

### Passo 3

"Apagar o pod pela API não adianta: é só um espelho. Remova o arquivo no nó."

```bash
# dentro do nó cka-worker2:
rm -f "$dir/intruso.yaml"
```

## Conferência

```bash
ambiente/cka verificar 19
```

"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."

## Erros comuns neste lab

- **Static pod vigia rodando no primeiro worker (aparece como vigia-<nome do nó>)** — Entre no nó (ambiente/cka ssh cka-worker) e crie o manifesto dentro da pasta de static pods. Gere o YAML com kubectl run --dry-run=client -o yaml.
- **O pod intruso não existe mais no segundo worker** — kubectl delete não resolve: o kubelet recria. Apague o arquivo do manifesto no nó.
- **Arquivo ~/cka/19/static-path.txt com o diretório de static pods configurado no kubelet** — No nó: grep staticPodPath /var/lib/kubelet/config.yaml

## Antes de gravar
- [ ] `ambiente/cka lab 19` com o cluster limpo
- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho
- [ ] Cronômetro na tela; a meta é o ritmo da prova
- [ ] `ambiente/cka limpar 19` depois
