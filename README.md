# Kadmira — kit do curso Certified Kubernetes Administrator

Os labs e os mock exams gratuitos do curso, para rodar na sua máquina com correção automática. As aulas ficam no site:
https://kadmira.com.br/cursos/cka

O curso é gratuito: as aulas ficam no site e pedem só uma conta. Este kit traz os labs, os simulados do curso
e os mock exams da trilha gratuita. Os mock exams da trilha premium fazem parte do plano Pro
(https://kadmira.com.br/assinar). O conteúdo é da Kadmira e é para estudo pessoal: https://kadmira.com.br/termos

## Começar
```bash
git clone https://github.com/jbtneto/kadmira-cka-gratuito.git
cd kadmira-cka-gratuito
ambiente/cka up       # cria o cluster local (pré-requisitos em ambiente/README.md)
ambiente/cka labs     # lista os labs
ambiente/cka lab 06   # prepara um lab e mostra o enunciado
ambiente/cka verificar 06
```
`ambiente/cka ajuda` mostra todos os comandos. O número do lab é o número da aula no site.

## O que tem aqui
| Pasta | Conteúdo |
|---|---|
| `ambiente/` | a linha de comando do curso e o cluster local ([README](ambiente/README.md)) |
| `labs/` | um lab por aula prática: enunciado, preparo e correção |
| `simulados/` | os mock exams ([README](simulados/README.md)) |
| `solucoes/` | a solução comentada de cada lab e mock (`ambiente/cka solucao <n>`) |

## Atualizações
Corrigimos e acrescentamos labs com frequência. Para receber: `git pull`.
Achou um erro? Escreva para contato@kadmira.com.br com o número do lab e a saída do `verificar`.

<sub>Versão do kit: fb5b93a</sub>
