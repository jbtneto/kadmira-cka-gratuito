# Lab 94 — Simulado 3

**Regras.** 10 tarefas, 75 minutos, nota de corte 66%. Pode consultar `kubernetes.io/docs`. Não veja as
dicas nem a solução antes de terminar. O relógio começou quando você rodou `ambiente/cka lab 94`.

**Em duas sessões.** Na plataforma, cada sessão de lab dura no máximo 60 minutos. Para fazer este simulado em
duas sessões: `ambiente/cka lab 94 a` (tarefas T01 a T05, 35 minutos) e depois `ambiente/cka lab 94 b` (T06 a T10, 40 minutos);
corrija com `ambiente/cka verificar 94 a` ou `b`. Cada parte tem nota de 0 a 100. Sem a letra, vale a prova inteira
(10 tarefas, 75 minutos).

Todas as tarefas são no namespace `prova3`, salvo indicação. Imagem para pods novos: `busybox:1.37` com
`sleep 360000`, a não ser que a tarefa diga outra.

| # | Peso | Tarefa |
|---|---|---|
| T01 | 8% | Crie o Job `relatorio` (`busybox:1.37`, comando `echo ok`) que execute **3** vezes com sucesso, **uma por vez**. |
| T02 | 8% | Crie o CronJob `limpeza` (`busybox:1.37`, comando `echo limpando`) que rode a cada 5 minutos e guarde só os 2 últimos Jobs concluídos. |
| T03 | 10% | A última atualização do Deployment `site` quebrou a aplicação. Volte para a versão anterior. |
| T04 | 10% | Crie o pod `seguro`: usuário `1001`, sistema de arquivos raiz somente leitura e todas as capabilities removidas. |
| T05 | 8% | Crie o Secret `banco` com `usuario=app` e `senha=tr0que-me`, e o pod `cliente-db` com as variáveis `DB_USUARIO` e `DB_SENHA` vindas desse Secret. |
| T06 | 10% | Ponha o label `camada=dados` no primeiro worker e crie o pod `cache`, que só pode rodar em nós com esse label. |
| T07 | 10% | Crie o Service `interno` (ClusterIP) que entregue a porta `8080` na porta 80 dos pods do Deployment `site`. |
| T08 | 12% | O PV `pv-prova3` está em `Released`, com dados. Sem apagá-lo, ligue-o ao PVC novo `recuperado` (1Gi, `ReadWriteOnce`, classe `prova3`). |
| T09 | 12% | O segundo worker está `NotReady`. Descubra por quê e conserte. |
| T10 | 12% | Crie o DaemonSet `coletor` (`busybox:1.37`, `sleep 360000`) que rode em **todos** os nós, inclusive no control plane. |

Corrigir e ver a nota: `ambiente/cka verificar 94`
