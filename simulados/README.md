# Mock exams da CKA

Dez provas no formato da CKA, cada uma em **duas partes de 8 tarefas e 60 minutos** (a sessão de lab da plataforma
tem teto de 60 minutos), nota de corte de 66%, com correção automática tarefa por tarefa, nota e solução comentada. São provas à parte dos simulados do curso (as últimas aulas): tarefas
novas, mais tarefas por prova e o peso de cada domínio igual ao do currículo oficial.

| Trilha | Provas | Acesso |
|---|---|---|
| Gratuita | `g1a`, `g1b`, `g2a`, `g2b` | qualquer conta |
| Premium | `p1a`, `p1b` ... `p8a`, `p8b` | ainda não disponível |

A prova real dura 120 minutos: para simular, faça as partes A e B em seguida. Cada parte tem nota de 0 a 100%.

A lista, com o resumo de cada prova, está em `trilhas.yaml` (é o que o site mostra na página do curso) e em
`ambiente/cka mocks`.

## Como fazer uma prova
```
ambiente/cka up              # o mesmo cluster dos labs do curso
ambiente/cka mock g1a        # prepara o cenário, mostra o enunciado e liga o relógio
ambiente/cka verificar g1a   # corrige e dá a nota (pode rodar quantas vezes quiser)
ambiente/cka dica g1a        # dicas, tarefa por tarefa (só depois de terminar)
ambiente/cka solucao g1a     # solução comentada
ambiente/cka limpar g1a      # desfaz tudo o que a prova criou e mudou no cluster
```
Faça uma prova por vez e limpe antes de começar a próxima. Os arquivos de resposta ficam em `~/cka/mock-<id>/`.

## Como as provas são montadas
Cada prova tem 5 de troubleshooting (30%), 4 de arquitetura e configuração do cluster (25%), 3 de serviços e rede (20%), 2 de cargas e agendamento (15%) e 2 de armazenamento (10%).
A parte A leva 3, 2, 1, 1 e 1 tarefas desses domínios e a parte B, 2, 2, 2, 1 e 1; os pesos de cada parte somam 100,
e a média das duas partes dá os pesos do currículo.

## Limites que quem faz a prova precisa conhecer
- **Um cluster só.** A prova real dá um cluster por tarefa. Aqui as 8 tarefas de cada parte dividem o cluster do curso: quando a
  prova tem um defeito no control plane, o enunciado avisa qual tarefa resolver primeiro.
- **Tarefas se repetem entre provas, com outros nomes e valores.** O banco tem menos tarefas diferentes do que as 160
  posições das dez provas; nenhuma prova repete uma tarefa dentro dela.
- **Fora dos mocks**: upgrade do cluster com `kubeadm`, entrada de nó com `kubeadm join`, restauração do etcd (o
  cluster voltaria no tempo e desfaria as outras tarefas) e Helm. Esses temas estão nos labs 20, 22, 24 e 37 do curso.
