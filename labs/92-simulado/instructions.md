# Lab 92 — Simulado final

**Regras.** 13 tarefas, 90 minutos, corte de 66%. Sem consultar as soluções. Pode consultar
kubernetes.io/docs, gateway-api.sigs.k8s.io e `kubectl explain`, como na prova. O relógio começou quando
você rodou `ambiente/cka lab 92`.

**Em duas sessões.** Na plataforma, cada sessão de lab dura no máximo 60 minutos. Para fazer este simulado em
duas sessões: `ambiente/cka lab 92 a` (tarefas T01 a T07, 45 minutos) e depois `ambiente/cka lab 92 b` (T08 a T13, 45 minutos);
corrija com `ambiente/cka verificar 92 a` ou `b`. Cada parte tem nota de 0 a 100. Sem a letra, vale a prova inteira
(13 tarefas, 90 minutos).

Namespace principal: `prova`. Arquivos em `~/cka/92/`. Nós: `cka-control-plane`, `cka-worker`, `cka-worker2`.

| # | Peso | Tarefa |
|---|---|---|
| T01 | 6% | Crie a ServiceAccount `auditor` em `prova`. Ela deve poder **ler** os recursos do namespace `prova` usando o ClusterRole `view` que já existe, e não deve ter acesso a nenhum outro namespace. |
| T02 | 7% | Crie o Deployment `web` em `prova`: imagem `nginx:1.27-alpine`, 3 réplicas, label `tier=front` no Deployment, requests de `50m` de CPU e `32Mi` de memória. |
| T03 | 6% | Exponha o `web` com o Service `web-np`, tipo NodePort, porta 80, porta de nó `30090`. |
| T04 | 6% | Crie o pod `fixo` (imagem `busybox:1.37`, comando `sleep 360000`) em `prova`, rodando obrigatoriamente no nó `cka-worker2`. |
| T05 | 7% | Crie o ConfigMap `parametros` com `LIMITE=10` e o pod `leitor` (imagem `busybox:1.37`, `sleep 360000`) montando esse ConfigMap em `/etc/parametros`. |
| T06 | 8% | Crie o PV `pv-prova` (100Mi, `ReadWriteOnce`, classe `prova`, hostPath `/mnt/prova`) e o PVC `pvc-prova` em `prova` (50Mi, `ReadWriteOnce`, classe `prova`). Eles devem ficar ligados. |
| T07 | 9% | No namespace `prova-db`, o Service `banco` (porta 80) deve aceitar conexões **somente** de pods com o label `acesso=banco` do namespace `prova`. Use os pods `com-acesso` e `sem-acesso` para testar. |
| T08 | 8% | O Deployment `quebrado` em `prova` não sobe. Deixe as 2 réplicas prontas. |
| T09 | 6% | Grave em `~/cka/92/erros.txt` apenas as linhas com `ERRO` do log do pod `registrador`. |
| T10 | 8% | Crie um static pod chamado `sentinela` no nó do control plane (imagem `busybox:1.37`, comando `sleep 360000`). |
| T11 | 7% | Crie o HPA `web` para o Deployment `web`: mínimo 3, máximo 5, alvo de 70% de CPU. |
| T12 | 10% | Já existe o Gateway `prova-gw` em `prova`. Crie a HTTPRoute `prova-rota` que entregue o host `prova.exemplo.local` no Service `web`, porta 80. Crie também o Service `web` (ClusterIP, porta 80) se ainda não existir. |
| T13 | 12% | Tire um snapshot do etcd e salve em `/opt/prova/etcd.db`, no nó do control plane. |

## Estratégia
- Leia todas as tarefas em dois minutos. Comece pelas que você faz de olhos fechados.
- Tarefa travada por mais de oito minutos: anote e siga. Volte no fim.
- Confira o namespace antes de cada comando.

Nota e correção: `ambiente/cka verificar 92`
