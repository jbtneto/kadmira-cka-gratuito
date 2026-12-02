# Lab 03 — kubectl rápido

**Cenário.** Você tem duas horas de prova e cerca de dezesseis tarefas. Quem escreve YAML do zero não termina.
Este lab treina o que você vai repetir em quase toda questão.

**Onde:** namespace `treino`. Arquivos em `~/cka/03/`.

## Tarefas
1. Crie o pod `web` com a imagem `nginx:1.27-alpine` e o label `camada=front`.
2. Crie o Deployment `api` (imagem `nginx:1.27-alpine`) com 3 réplicas e exponha-o com um Service `api` na porta 80.
3. Gere o arquivo `~/cka/03/job.yaml` com um Job `relatorio` (imagem `busybox:1.37`, comando `date`),
   **sem criar o Job no cluster**.
4. Grave em `~/cka/03/nos.txt` uma linha por nó, com o nome do nó e a versão do kubelet.

## Regras do jogo
- Nenhum editor de texto é necessário. Tente resolver tudo com `kubectl create`, `run`, `expose` e `-o`.
- `kubectl <comando> --help` e `kubectl explain` valem. Na prova eles também estão disponíveis.

Corrigir: `ambiente/cka verificar 03`
