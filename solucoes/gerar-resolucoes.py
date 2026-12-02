#!/usr/bin/env python3
"""Gera o roteiro do vídeo de resolução de cada lab: solucoes/NN-slug/resolucao.md.

Uso:  python3 solucoes/gerar-resolucoes.py          (todos)
      python3 solucoes/gerar-resolucoes.py 15       (só o lab 15)

Fontes: labs/NN-slug/lab.yaml (título, descrição, tarefas e dicas) e solucoes/NN-slug/solucao.sh
(a solução que passa no teste automático). Os comentários da solução viram as falas; os comandos são
traduzidos do script para o que se digita no terminal (por exemplo, `no "$W1" x` vira "dentro do nó
cka-worker: x"). A tradução é automática: confira os comandos ao ensaiar. Só biblioteca padrão.
"""
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent
NOS = {"$CP": "cka-control-plane", "$W1": "cka-worker", "$W2": "cka-worker2",
       "$cp": "cka-kubeadm-control-plane", "$w": "cka-kubeadm-worker"}
FIXOS = {"$KUBEADM_CLUSTER": "cka-kubeadm", "$KUBEADM_KUBECONFIG": "~/.kube/cka-kubeadm.config",
         "$IMG_NGINX": "nginx:1.27-alpine", "$IMG_BUSYBOX": "busybox:1.37", "$KUBEADM_VERSAO_ALVO": "v1.37"}
IGNORAR = re.compile(r"^(set -|\. \"\$\(dirname|espera |sleep |#!/)")


def campo(yaml, nome):
    m = re.search(rf"^{nome}: *(.*)$", yaml, re.M)
    return m.group(1).strip().strip('"') if m else ""


def tarefas(yaml):
    itens = []
    for bloco in yaml.split("  - id: ")[1:]:
        t = re.search(r"^    titulo: *(.*)$", bloco, re.M)
        d = re.search(r"^    dica: *(.*)$", bloco, re.M)
        limpa = lambda s: s.strip().strip('"').replace('\\"', '"').replace("\\\\", "\\")
        itens.append((limpa(t.group(1)) if t else "", limpa(d.group(1)) if d else ""))
    return itens


def traduz(linha, variaveis):
    for k, v in list(variaveis.items()) + list(FIXOS.items()):
        linha = linha.replace('"%s"' % k, v).replace(k + "/", v + "/")
        linha = re.sub(re.escape(k) + r"(?![A-Za-z0-9_])", v, linha)
    linha = re.sub(r'"\$home/([^"$]*)"', r"~/cka/\1", linha).replace("$home/", "~/cka/")
    m = re.match(r'^(\s*)(?:no|docker exec) "?(\$\w+)"? (.*)$', linha)
    if m and m.group(2) in NOS:
        return f"{m.group(1)}# dentro do nó {NOS[m.group(2)]}:\n{m.group(1)}{m.group(3)}"
    for k, v in NOS.items():
        linha = re.sub(re.escape(k) + r"(?![A-Za-z0-9_])", v, linha)
    return linha


def blocos(script):
    """Devolve [(falas, comandos)] na ordem do script."""
    variaveis, saida, falas, cmds, heredoc = {}, [], [], [], None
    for bruta in script.splitlines():
        linha = bruta.rstrip()
        if heredoc:
            cmds.append(linha)
            if linha.strip() == heredoc:
                heredoc = None
            continue
        if not linha.strip() or IGNORAR.match(linha.strip()):
            continue
        if linha.lstrip().startswith("#"):
            texto = linha.lstrip()[1:].strip()
            if texto.startswith(("Solução comentada", "ATENÇÃO", "Na prova, os comandos de dentro")) and not saida and not cmds:
                continue
            if cmds:                      # um comentário depois de comandos abre um bloco novo
                saida.append((falas, cmds))
                falas, cmds = [], []
            falas.append(texto)
            continue
        m = re.match(r'^(\w+)=("?)([^"$`(]*)\2$', linha)
        if m and not saida and not cmds:   # variáveis simples do topo: substituídas no texto
            variaveis["$" + m.group(1)] = m.group(3)
            continue
        h = re.search(r"<<-?'?(\w+)'?", linha)
        if h:
            heredoc = h.group(1)
        cmds.append(traduz(linha, variaveis))
    if falas or cmds:
        saida.append((falas, cmds))
    return saida, variaveis


def gerar(lab):
    slug = lab.name
    numero = slug.split("-")[0]
    yaml = (lab / "lab.yaml").read_text(encoding="utf-8")
    sol = RAIZ / "solucoes" / slug / "solucao.sh"
    lista, variaveis = blocos(sol.read_text(encoding="utf-8"))
    titulo, descricao = campo(yaml, "titulo"), campo(yaml, "descricao")
    minutos = max(5, int(campo(yaml, "duracao_min") or 20) // 3)
    nao_testado = "teste: manual" in yaml
    o = [f"# Resolução do lab {numero} — {titulo}", "",
         "- **Status**: rascunho (gerado por `solucoes/gerar-resolucoes.py`; não edite à mão: mude a solução ou o lab e gere de novo)",
         f"- **Aula**: {numero}",
         f"- **Duração alvo**: {minutos} minutos",
         "- **Formato**: tela cheia no terminal, sem slides, com cronômetro visível",
         f"- **Comandos**: os de `solucoes/{slug}/solucao.sh`, "
         + ("que **ainda não passou** pelo teste automático (depende de kind ou helm)" if nao_testado
            else "que passa no teste automático (`ambiente/testar-labs.sh " + numero + "`)"),
         "", "## Abertura (até 20 segundos)", "",
         f'"Resolução do lab {numero}. {descricao}"', "",
         f'"Se você ainda não tentou, pause o vídeo e rode `ambiente/cka lab {numero}`. A resolução vale mais depois de uma tentativa."',
         "", "## O que será resolvido", ""]
    for i, (t, _) in enumerate(tarefas(yaml), 1):
        o.append(f"{i}. {t}")
    o += ["", "## Passo a passo", "",
          "As falas vêm dos comentários da solução. Os comandos foram traduzidos do script para o terminal;",
          "linhas de espera do script foram retiradas: na gravação, espere olhando `kubectl get ... -w`.", ""]
    for n, (falas, cmds) in enumerate(lista, 1):
        o.append(f"### Passo {n}")
        o.append("")
        if falas:
            fala = " ".join(re.sub(r"^\d+[a-z]?\) ?(e \d+\) ?)?", "", f) for f in falas)
            o.append('"' + fala.replace('"', "'") + '"')
            o.append("")
        if cmds:
            o += ["```bash"] + cmds + ["```", ""]
            if any("\\$" in c or '\\"' in c for c in cmds):
                o += [f"> Este bloco saiu do script com aspas e barras de escape. Na gravação, digite os comandos",
                      f"> equivalentes um a um, como no roteiro da aula {numero}.", ""]
    o += ["## Conferência", "", "```bash", f"ambiente/cka verificar {numero}", "```", "",
          '"Tudo verde. Na prova não existe esse comando: a conferência é sua, com `get`, `describe` e um teste de ponta a ponta."',
          "", "## Erros comuns neste lab", ""]
    for t, d in tarefas(yaml):
        if d:
            o.append(f"- **{t}** — {d}")
    o += ["", "## Antes de gravar",
          f"- [ ] `ambiente/cka lab {numero}` com o cluster limpo",
          "- [ ] Ensaiar uma vez seguindo este roteiro e corrigir qualquer comando que a tradução automática tenha deixado estranho",
          "- [ ] Cronômetro na tela; a meta é o ritmo da prova",
          f"- [ ] `ambiente/cka limpar {numero}` depois", ""]
    (RAIZ / "solucoes" / slug / "resolucao.md").write_text("\n".join(o), encoding="utf-8")
    return len(lista)


def main():
    alvos = sys.argv[1:]
    total = 0
    for lab in sorted((RAIZ / "labs").iterdir()):
        if not (lab / "lab.yaml").exists() or (alvos and lab.name.split("-")[0] not in alvos):
            continue
        print(f"{lab.name}: {gerar(lab)} passos")
        total += 1
    print(f"{total} resolução(ões) gerada(s).")


if __name__ == "__main__":
    main()
