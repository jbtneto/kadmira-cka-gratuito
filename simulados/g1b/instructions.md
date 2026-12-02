# CKA — Mock exam 1, parte B — 8 tarefas em 60 minutos

**Regras.** 8 tarefas, 60 minutos, nota de corte 66%. Pode consultar `kubernetes.io/docs`. Não veja as dicas nem a solução antes de
terminar. O relógio começou quando você rodou `ambiente/cka mock g1b`. Leia o peso de cada tarefa: as que
você não souber, pule e volte no fim.

Nós: `cka-control-plane`, `cka-worker` (primeiro worker) e `cka-worker2` (segundo worker). Para entrar num nó: `ambiente/cka ssh <nó>`. Arquivos de resposta ficam em
`~/cka/mock-g1b/` (a pasta já existe). Imagem para pods novos, quando a tarefa não disser outra: `busybox:1.37` com
o comando `sleep 360000`.

**Prova em partes.** Esta é a parte B (2 de 2) do mock exam 1. A prova real dura 120 minutos;
aqui cada sessão de lab tem no máximo 60. Para simular a prova inteira, faça as partes em seguida. A nota
é de cada parte, de 0 a 100%.

| # | Peso | Tarefa |
|---|---|---|
| T01 | 13% | No namespace `g1b-painel-svc`, exponha o Deployment `painel` para fora do cluster com o Service `painel-externo`, do tipo NodePort: porta 80 do Service e porta `31000` em cada nó. |
| T02 | 13% | Crie no primeiro worker um **static pod** chamado `vigia-g1b`, com a imagem `busybox:1.37` e o comando `sleep 360000`. |
| T03 | 15% | Marque o primeiro worker com o label `disco=ssd`. No namespace `g1b-banco`, crie o Deployment `banco` (2 réplicas, `busybox:1.37`, comando `sleep 360000`) que só possa ser agendado em nós com esse label. |
| T04 | 12% | As execuções do CronJob `fechamento` (namespace `g1b-fechamento`) nunca concluem. Conserte o CronJob e dispare agora, a partir dele, um Job chamado `fechamento-manual`, que precisa concluir. |
| T05 | 13% | No namespace `g1b-vendas`, crie o Ingress `vendas` (classe `traefik`) que entrega qualquer caminho de `vendas.g1b.exemplo.local` no Service `vendas`, porta 80. Para testar, de dentro de um nó: `curl -H 'Host: vendas.g1b.exemplo.local' localhost:30880`. |
| T06 | 10% | No namespace `g1b-leitor`, o pod `leitor` está `Pending` porque o PVC `acervo` não se liga ao PV `g1b-pv-acervo`, criado para ele. Conserte **sem alterar nem recriar o PV**: o pod precisa rodar com o volume em `/acervo`. |
| T07 | 12% | Acrescente ao seu kubeconfig o contexto `g1b-dev`, com o mesmo cluster e o mesmo usuário do contexto atual e o namespace `g1b-dev`. Não troque o contexto atual. |
| T08 | 12% | O segundo worker está `NotReady`. Conserte o nó, de modo que o defeito não volte depois de um reboot, e confirme que o Deployment `ronda` (namespace `g1b-ronda`), que só roda nesse nó, fica com as 2 réplicas prontas. |

Corrigir e ver a nota: `ambiente/cka verificar g1b`
