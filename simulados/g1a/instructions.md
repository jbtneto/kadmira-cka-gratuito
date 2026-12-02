# CKA — Mock exam 1, parte A — 8 tarefas em 60 minutos

**Regras.** 8 tarefas, 60 minutos, nota de corte 66%. Pode consultar `kubernetes.io/docs`. Não veja as dicas nem a solução antes de
terminar. O relógio começou quando você rodou `ambiente/cka mock g1a`. Leia o peso de cada tarefa: as que
você não souber, pule e volte no fim.

Nós: `cka-control-plane`, `cka-worker` (primeiro worker) e `cka-worker2` (segundo worker). Para entrar num nó: `ambiente/cka ssh <nó>`. Arquivos de resposta ficam em
`~/cka/mock-g1a/` (a pasta já existe). Imagem para pods novos, quando a tarefa não disser outra: `busybox:1.37` com
o comando `sleep 360000`.

**Prova em partes.** Esta é a parte A (1 de 2) do mock exam 1. A prova real dura 120 minutos;
aqui cada sessão de lab tem no máximo 60. Para simular a prova inteira, faça as partes em seguida. A nota
é de cada parte, de 0 a 100%.

| # | Peso | Tarefa |
|---|---|---|
| T01 | 12% | O Deployment `faturas` (namespace `g1a-faturas`) não tem nenhuma réplica pronta. Conserte: ele deve rodar o nginx da linha 1.27, com 2 réplicas. |
| T02 | 13% | No namespace `g1a-deploys`, a ServiceAccount `deploy-bot` (já existe) precisa de `get`, `list`, `update` e `patch` em Deployments. Nada além disso. Use o nome `gerencia-deploys` para a Role e para o RoleBinding. |
| T03 | 14% | No namespace `g1a-api-interna`, crie a NetworkPolicy `so-front`: os pods `app=api` só aceitam conexões na porta TCP 80 vindas de pods com o label `papel=front`. |
| T04 | 15% | No namespace `g1a-loja-app`, atualize o Deployment `loja` para a imagem `nginx:1.28-alpine` e deixe-o com 4 réplicas. |
| T05 | 12% | No namespace `g1a-estoque`, o pod `cliente` não recebe resposta de `http://estoque`. Conserte o Service; não mexa no Deployment. |
| T06 | 10% | Crie o PersistentVolume `g1a-pv-dados` (`200Mi`, `ReadWriteOnce`, `hostPath` `/mnt/mock-g1a`, classe `manual-g1a`). No namespace `g1a-volume`, crie o PVC `dados` (`100Mi`, mesma classe) e o pod `grava` com o PVC montado em `/dados`. |
| T07 | 12% | Faça um snapshot do etcd do cluster em `/opt/mock/g1a/etcd-backup.db`, no nó do control plane. O `etcdctl` está instalado no nó; os certificados são os indicados no manifesto do etcd. |
| T08 | 12% | O pod `coletor` (namespace `g1a-coleta`) tem dois containers. Grave em `~/cka/mock-g1a/erros.txt` as linhas do log do container `api` que contêm `ERRO`, e só elas. |

Corrigir e ver a nota: `ambiente/cka verificar g1a`
