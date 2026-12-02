# CKA — Mock exam 2, parte A — 8 tarefas em 60 minutos

**Regras.** 8 tarefas, 60 minutos, nota de corte 66%. Pode consultar `kubernetes.io/docs`. Não veja as dicas nem a solução antes de
terminar. O relógio começou quando você rodou `ambiente/cka mock g2a`. Leia o peso de cada tarefa: as que
você não souber, pule e volte no fim.

Nós: `cka-control-plane`, `cka-worker` (primeiro worker) e `cka-worker2` (segundo worker). Para entrar num nó: `ambiente/cka ssh <nó>`. Arquivos de resposta ficam em
`~/cka/mock-g2a/` (a pasta já existe). Imagem para pods novos, quando a tarefa não disser outra: `busybox:1.37` com
o comando `sleep 360000`.

**Prova em partes.** Esta é a parte A (1 de 2) do mock exam 2. A prova real dura 120 minutos;
aqui cada sessão de lab tem no máximo 60. Para simular a prova inteira, faça as partes em seguida. A nota
é de cada parte, de 0 a 100%.

**Atenção.** A prova real dá um cluster por tarefa; aqui há um só. A T01 é um defeito no control plane desse
cluster: enquanto ela não for resolvida, outras tarefas podem não funcionar. Comece por ela.

| # | Peso | Tarefa |
|---|---|---|
| T01 | 12% | Pods novos ficam `Pending` no cluster inteiro, como o pod `agendado` do namespace `g2a-agenda`. Encontre a causa no control plane e conserte. |
| T02 | 12% | No namespace `g2a-relatorio`, os pods do Deployment `relatorio` não iniciam. Conserte sem criar objetos novos: a variável `REGIAO` do container precisa chegar com o valor que já está guardado no namespace. |
| T03 | 13% | A ServiceAccount `inspetor` (namespace `g2a-inspecao`, já existe) precisa de `get` e `list` em nós, no cluster inteiro, e de nada mais. Use os nomes `g2a-ver-nos` (ClusterRole) e `g2a-inspetor-nos` (ClusterRoleBinding). |
| T04 | 14% | No namespace `g2a-dados`, crie duas NetworkPolicies: `negar-tudo`, que por padrão recusa toda entrada em todos os pods do namespace; e `db-da-api`, que deixa os pods `app=db` receberem, na porta TCP 80, apenas dos pods `app=api`. |
| T05 | 15% | No namespace `g2a-app-config`: crie o ConfigMap `app-config` com `MODO=producao` e o Secret `app-senha` com `SENHA=mock-g2a`. Crie o pod `app` que recebe `MODO` como variável de ambiente (vinda do ConfigMap) e tem o Secret montado como arquivos em `/etc/senha`. |
| T06 | 12% | No namespace `g2a-cotacao`, o pod `cliente` recebe conexão recusada em `http://cotacao`, embora os pods da aplicação estejam prontos. Conserte o Service. |
| T07 | 12% | Há um CertificateSigningRequest pendente chamado `g2a-bia`. Aprove-o, grave o certificado emitido em `~/cka/mock-g2a/bia.crt` e dê ao usuário `bia` permissão de `get` e `list` em pods no namespace `g2a-projetos`, e nada mais. |
| T08 | 10% | Crie a StorageClass `g2a-rapido`, com o mesmo provisionador da classe padrão do cluster, política `Retain` e `volumeBindingMode: WaitForFirstConsumer`. No namespace `g2a-rapido-sc`, crie o PVC `dados` (`100Mi`, classe `g2a-rapido`) e o pod `usa`, com o PVC em `/dados`. Grave em `~/cka/mock-g2a/pv.txt` o nome do PV que foi criado para o PVC. |

Corrigir e ver a nota: `ambiente/cka verificar g2a`
