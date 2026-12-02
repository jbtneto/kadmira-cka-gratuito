# Lab 19 — Static pods

**Cenário.** O time de segurança quer um pod de vigilância que suba junto com o nó, mesmo que a API esteja fora.
E alguém deixou um pod estranho no outro worker: você apaga, ele volta.

**Nós:** `cka-worker` (primeiro worker) e `cka-worker2` (segundo). Para entrar num nó: `ambiente/cka ssh cka-worker`.

## Tarefas
1. No nó `cka-worker`, crie um **static pod** chamado `vigia`, imagem `busybox:1.37`, comando `sleep 3600`.
2. Faça o pod `intruso` do nó `cka-worker2` sumir de vez.
3. Grave em `~/cka/19/static-path.txt` o diretório em que o kubelet procura manifestos de static pod.

## Para pensar
- Por que `kubectl delete pod intruso-cka-worker2` não resolve?
- Os componentes do control plane rodam do mesmo jeito. Onde estão os manifestos deles?

Corrigir: `ambiente/cka verificar 19`
