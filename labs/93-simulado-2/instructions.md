# Lab 93 — Simulado 2

**Regras.** 10 tarefas, 75 minutos, nota de corte 66%. Pode consultar `kubernetes.io/docs`. Não veja as
dicas nem a solução antes de terminar. O relógio começou quando você rodou `ambiente/cka lab 93`.

**Em duas sessões.** Na plataforma, cada sessão de lab dura no máximo 60 minutos. Para fazer este simulado em
duas sessões: `ambiente/cka lab 93 a` (tarefas T01 a T05, 35 minutos) e depois `ambiente/cka lab 93 b` (T06 a T10, 40 minutos);
corrija com `ambiente/cka verificar 93 a` ou `b`. Cada parte tem nota de 0 a 100. Sem a letra, vale a prova inteira
(10 tarefas, 75 minutos).

Todas as tarefas são no namespace `prova2`, salvo indicação. Imagem para pods novos: `busybox:1.37` com
`sleep 360000`, a não ser que a tarefa diga outra.

| # | Peso | Tarefa |
|---|---|---|
| T01 | 8% | A ServiceAccount `inspetor` (já existe) precisa de `get` e `list` em **nós**, no cluster inteiro. Use os nomes `ver-nos` e `inspetor-nos`. |
| T02 | 10% | Atualize o Deployment `loja` para `nginx:1.28-alpine` e deixe-o com 4 réplicas. |
| T03 | 10% | Crie o pod `duplo` com dois containers: `web` (`nginx:1.27-alpine`) e `leitor` (`busybox:1.37`). Um `emptyDir` é montado em `/usr/share/nginx/html` no `web` e em `/dados` no `leitor`. |
| T04 | 8% | Crie a PriorityClass `alta`, valor `50000`, e o pod `urgente` usando essa classe. |
| T05 | 8% | Impeça que o segundo worker receba pods novos, **sem** tirar os que já estão nele. |
| T06 | 12% | Crie o PV `pv-prova2` (100Mi, `ReadWriteOnce`, `hostPath` `/mnt/prova2`, classe `prova2`), o PVC `dados` (50Mi, mesma classe) e o pod `grava` com o PVC montado em `/dados`. |
| T07 | 12% | Crie a NetworkPolicy `so-front`: os pods `app=api` só aceitam conexões na porta TCP 80 vindas de pods com `papel=front`. |
| T08 | 10% | Acrescente ao seu kubeconfig o contexto `prova2`, com o mesmo cluster e usuário do contexto atual e o namespace `prova2`. Não troque o contexto atual. |
| T09 | 14% | O Deployment `fila` não tem nenhuma réplica pronta. Conserte. |
| T10 | 8% | Grave em `~/cka/93/nos.txt` uma linha por nó, com o nome do nó e a versão do kubelet. |

Corrigir e ver a nota: `ambiente/cka verificar 93`
