# Lab 37 — Helm

**Cenário.** O cluster não tem metrics-server: `kubectl top nodes` falha. Instale-o com Helm.

**Onde:** namespace `kube-system`. Arquivos em `~/cka/37/`.

## Tarefas
1. Adicione o repositório de charts `metrics-server`:
   `https://kubernetes-sigs.github.io/metrics-server/`
2. Instale o chart `metrics-server/metrics-server` como a release `metrics-server` em `kube-system`.
   Neste cluster o kubelet usa certificado autoassinado: o metrics-server precisa do argumento
   `--kubelet-insecure-tls` (valor `args` do chart).
3. Atualize a release para **2 réplicas**, sem perder o valor anterior.
4. Grave em `~/cka/37/valores.yaml` os valores aplicados na release.

## Comandos para se orientar
```bash
helm search repo metrics-server
helm show values metrics-server/metrics-server | less
helm list -A
helm history metrics-server -n kube-system
helm template metrics-server metrics-server/metrics-server | less    # mostra o YAML sem instalar
```

Corrigir: `ambiente/cka verificar 37`
