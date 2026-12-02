# Lab 83 — kubectl debug

**Cenário.** Namespace `depura`:
- `minimo`: roda uma imagem sem shell nem utilitários. `kubectl exec` não funciona.
- `quebrado`: termina com erro logo depois de iniciar. Não dá tempo de entrar.

## Tarefas
1. Acrescente ao pod `minimo` um container efêmero chamado `investigador` (imagem `busybox:1.37`) que
   enxergue os processos do container `app`.
2. De dentro dele, descubra o comando do processo 1 do container `app` e grave em `~/cka/83/processo.txt`.
3. Crie `quebrado-debug`, uma cópia do pod `quebrado` cujo container `app` rode `sleep 360000` no lugar do
   comando original, para poder entrar e investigar. Não apague o `quebrado`.

## Comandos para se orientar
```bash
kubectl -n depura exec minimo -- sh                 # falha: não há shell
kubectl -n depura logs quebrado
kubectl debug --help | grep -A12 Examples
```

Corrigir: `ambiente/cka verificar 83`
