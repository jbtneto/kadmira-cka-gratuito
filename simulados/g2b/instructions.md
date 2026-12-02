# CKA — Mock exam 2, parte B — 8 tarefas em 60 minutos

**Regras.** 8 tarefas, 60 minutos, nota de corte 66%. Pode consultar `kubernetes.io/docs`. Não veja as dicas nem a solução antes de
terminar. O relógio começou quando você rodou `ambiente/cka mock g2b`. Leia o peso de cada tarefa: as que
você não souber, pule e volte no fim.

Nós: `cka-control-plane`, `cka-worker` (primeiro worker) e `cka-worker2` (segundo worker). Para entrar num nó: `ambiente/cka ssh <nó>`. Arquivos de resposta ficam em
`~/cka/mock-g2b/` (a pasta já existe). Imagem para pods novos, quando a tarefa não disser outra: `busybox:1.37` com
o comando `sleep 360000`.

**Prova em partes.** Esta é a parte B (2 de 2) do mock exam 2. A prova real dura 120 minutos;
aqui cada sessão de lab tem no máximo 60. Para simular a prova inteira, faça as partes em seguida. A nota
é de cada parte, de 0 a 100%.

| # | Peso | Tarefa |
|---|---|---|
| T01 | 13% | No namespace `g2b-portal-gw`, publique a aplicação `portal` com a Gateway API: crie o Gateway `portal-gw` (classe `traefik`, listener HTTP na porta 80) e a HTTPRoute `portal-rota`, que liga o host `portal.g2b.exemplo.local` ao Service `portal`, porta 80. |
| T02 | 12% | O pod `importador` (namespace `g2b-lote`) reinicia sem parar. Sem alterá-lo, grave em `~/cka/mock-g2b/motivo.txt` a mensagem de erro que o container imprime antes de morrer e em `~/cka/mock-g2b/codigo.txt` o código de saída dele. |
| T03 | 13% | Grave em `~/cka/mock-g2b/nos.txt` uma linha por nó do cluster, com o nome do nó e o endereço `InternalIP` dele, separados por espaço. |
| T04 | 15% | No namespace `g2b-calculo`, o Deployment `calculo` precisa escalar sozinho: defina `requests.cpu` de `100m` no container e crie o HorizontalPodAutoscaler `calculo`, com mínimo de 2 réplicas, máximo de 5 e alvo de 60% de uso de CPU. |
| T05 | 13% | De dentro de um pod, consulte o nome DNS completo do Service `painel` do namespace `g2b-painel-dns` e grave a saída do `nslookup` em `~/cka/mock-g2b/dns.txt`. |
| T06 | 10% | No namespace `g2b-cache-mem`, crie o pod `cache` (`busybox:1.37`, comando `sleep 360000`) com um volume `emptyDir` em memória (`medium: Memory`), limitado a `64Mi`, montado em `/cache`. |
| T07 | 12% | Em `~/cka/mock-g2b/kustomize/base` há uma base do Kustomize. Sem alterar a base, crie um overlay em `~/cka/mock-g2b/kustomize/overlays/prod` que aplique tudo no namespace `g2b-prod`, ponha o prefixo `prod-` nos nomes, use 3 réplicas e troque a imagem para `nginx:1.28-alpine`. Aplique o overlay no cluster. |
| T08 | 12% | No namespace `g2b-nomes`, o pod `cliente` não consegue mais chamar `http://web` pelo nome, embora o Service responda pelo IP. O defeito não está na aplicação. Conserte. |

Corrigir e ver a nota: `ambiente/cka verificar g2b`
