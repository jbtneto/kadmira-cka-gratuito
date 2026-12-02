#!/usr/bin/env python3
"""Diagnóstico de estudo: onde estão as lacunas e o que estudar em seguida.

Lê o histórico de correções de quem estuda (uma linha por `ambiente/cka verificar`, gravada em
`~/cka/.historico.jsonl`) e os metadados dos labs e dos mock exams (`lab.yaml`), e responde:
  - quanto de cada domínio do currículo já foi praticado e com que acerto;
  - quais domínios pesam mais na prova e estão mais fracos (prioridade = peso na prova x lacuna);
  - quais tarefas a pessoa errou, quais labs refazer, quais aulas rever e quais labs ainda nem abriu.

Uso:
    python3 ambiente/diagnostico.py            relatório em texto
    python3 ambiente/diagnostico.py --json     os mesmos dados em JSON (para o site)
    python3 ambiente/diagnostico.py --historico outro.jsonl

Como a nota é calculada (regras simples, de propósito, para a pessoa conseguir conferir):
  - Cada lab vale de 0 a 1: 60% pelo resultado da ÚLTIMA correção e 40% pelo da PRIMEIRA. Quem só acerta depois de
    várias tentativas e de ver as dicas ainda não domina o tema, e a primeira tentativa mostra isso.
  - Domínio dos labs = média dos labs do domínio, contando como zero o lab que nunca foi corrigido.
  - Domínio dos mocks = pontos ganhos / pontos possíveis nas tarefas daquele domínio, na última correção de cada mock.
  - Domínio = média dos dois quando há mock corrigido; senão, só os labs.
  - Prioridade = peso do domínio na prova x (1 - domínio). É uma ordem de estudo, não uma previsão de nota.
Só a biblioteca padrão do Python; não precisa de cluster.
"""
import argparse
import json
import os
import pathlib
import re
import sys

RAIZ = pathlib.Path(__file__).resolve().parent.parent

# Código do domínio nos mock exams (simulados/banco.py) -> nome usado nos labs do curso.
DOMINIOS_MOCK = {
    "ts": "Troubleshooting",
    "cl": "Arquitetura, instalação e configuração",
    "rd": "Services e networking",
    "cg": "Workloads e scheduling",
    "st": "Storage",
}


def ler_lab(pasta):
    """Lê o lab.yaml sem depender de PyYAML: só os campos que o diagnóstico usa."""
    texto = (pasta / "lab.yaml").read_text(encoding="utf-8")

    def campo(nome, padrao=""):
        m = re.search(rf"^{nome}:\s*(.*)$", texto, re.M)
        return m.group(1).strip().strip('"') if m else padrao

    tarefas = []
    for bloco in re.split(r"^  - id:\s*", texto, flags=re.M)[1:]:
        linhas = bloco.splitlines()
        t = {"id": linhas[0].strip()}
        for l in linhas[1:]:
            m = re.match(r"^    (titulo|dom|peso):\s*(.*)$", l)
            if m:
                t[m.group(1)] = m.group(2).strip().strip('"').replace('\\"', '"')
        tarefas.append(t)
    dominio = campo("dominio")
    m = re.search(r"\((\d+)%\)", dominio)
    return {
        "pasta": pasta.name,
        "titulo": campo("titulo"),
        "aula": campo("aula"),
        "dominio": re.sub(r"\s*\(.*\)$", "", dominio),
        "peso_prova": int(m.group(1)) if m else 0,
        "duracao_min": int(campo("duracao_min", "0") or 0),
        "mock": pasta.parent.name == "simulados",
        "tarefas": tarefas,
    }


def ler_curso(raiz=RAIZ):
    labs = [ler_lab(p) for p in sorted((raiz / "labs").iterdir()) if (p / "lab.yaml").exists()]
    sim = raiz / "simulados"
    mocks = [ler_lab(p) for p in sorted(sim.iterdir()) if (p / "lab.yaml").exists()] if sim.is_dir() else []
    return labs, mocks


def ler_historico(caminho):
    """Uma linha JSON por correção: {"quando": ..., "lab": "31-rbac", "resultado": [{"id": ..., "ok": true}, ...]}."""
    tentativas = {}
    if not caminho.exists():
        return tentativas
    for linha in caminho.read_text(encoding="utf-8").splitlines():
        try:
            j = json.loads(linha)
            itens = {r["id"]: bool(r["ok"]) for r in j["resultado"]}
        except (ValueError, KeyError, TypeError):
            continue  # linha corrompida não derruba o relatório
        if itens:
            tentativas.setdefault(j["lab"], []).append(itens)
    return tentativas


def fracao(itens, tarefas):
    ids = [t["id"] for t in tarefas] or list(itens)
    ids = [i for i in ids if i in itens] or ids  # simulado feito em partes: a correção só traz as tarefas da parte
    return sum(1 for i in ids if itens.get(i)) / len(ids) if ids else 0.0


def diagnosticar(labs, mocks, tentativas):
    dominios = {}

    def dom(nome, peso=0):
        d = dominios.setdefault(nome, {"nome": nome, "peso_prova": 0, "labs": [], "mock_pontos": 0, "mock_total": 0, "erros": []})
        d["peso_prova"] = max(d["peso_prova"], peso)
        return d

    feitos = 0
    for lab in labs:
        ts = tentativas.get(lab["pasta"], [])
        d = dom(lab["dominio"], lab["peso_prova"])
        info = {"lab": lab["pasta"], "titulo": lab["titulo"], "aula": lab["aula"], "duracao_min": lab["duracao_min"], "tentativas": len(ts)}
        if ts:
            feitos += 1
            primeira, ultima = fracao(ts[0], lab["tarefas"]), fracao(ts[-1], lab["tarefas"])
            info.update(primeira=round(primeira, 2), ultima=round(ultima, 2), nota=round(0.6 * ultima + 0.4 * primeira, 2))
            # Tarefa que falhou na primeira correção é lacuna, mesmo que tenha sido consertada depois.
            for t in lab["tarefas"]:
                if t["id"] in ts[0] and not ts[0][t["id"]]:
                    d["erros"].append({"lab": lab["pasta"], "tarefa": t.get("titulo", t["id"]), "resolvida": bool(ts[-1].get(t["id"]))})
        else:
            info.update(primeira=None, ultima=None, nota=0.0)
        d["labs"].append(info)

    mocks_feitos = []
    for mock in mocks:
        ts = tentativas.get(mock["pasta"], [])
        if not ts:
            continue
        ultima, nota = ts[-1], 0
        for t in mock["tarefas"]:
            peso = int(t.get("peso", 0) or 0)
            nome = DOMINIOS_MOCK.get(t.get("dom", ""))
            if not nome or not peso:
                continue
            d = dom(nome)
            d["mock_total"] += peso
            if ultima.get(t["id"]):
                d["mock_pontos"] += peso
                nota += peso
            else:
                d["erros"].append({"lab": f"mock {mock['pasta']}", "tarefa": t.get("titulo", t["id"]), "resolvida": False})
        mocks_feitos.append({"mock": mock["pasta"], "nota": nota, "tentativas": len(ts)})

    saida = []
    for d in dominios.values():
        n = len(d["labs"])
        dom_labs = sum(l["nota"] for l in d["labs"]) / n if n else None
        dom_mock = d["mock_pontos"] / d["mock_total"] if d["mock_total"] else None
        partes = [x for x in (dom_labs, dom_mock) if x is not None]
        dominio = sum(partes) / len(partes) if partes else 0.0
        saida.append({
            "nome": d["nome"],
            "peso_prova": d["peso_prova"],
            "labs_total": n,
            "labs_feitos": sum(1 for l in d["labs"] if l["tentativas"]),
            "acerto_primeira": (lambda f: round(sum(l["primeira"] for l in f) / len(f), 2) if f else None)([l for l in d["labs"] if l["tentativas"]]),
            "dominio_labs": None if dom_labs is None else round(dom_labs, 2),
            "dominio_mocks": None if dom_mock is None else round(dom_mock, 2),
            "dominio": round(dominio, 2),
            "prioridade": round(d["peso_prova"] * (1 - dominio), 1),
            "refazer": [l for l in d["labs"] if l["tentativas"] and l["nota"] < 0.8],
            "nunca_abertos": [l for l in d["labs"] if not l["tentativas"]],
            "erros": d["erros"],
        })
    saida.sort(key=lambda d: (-d["prioridade"], d["nome"]))
    return {"labs_total": len(labs), "labs_feitos": feitos, "mocks": mocks_feitos, "dominios": saida}


def proximos_passos(diag, limite=6):
    """Fila de estudo: dentro dos domínios mais prioritários, primeiro refazer o que foi mal, depois o que falta abrir."""
    passos = []
    for d in diag["dominios"]:
        if d["peso_prova"] == 0:
            continue
        for l in sorted(d["refazer"], key=lambda l: l["nota"]):
            passos.append({"acao": "rever a aula e refazer o lab", "dominio": d["nome"], **l})
        for l in d["nunca_abertos"]:
            passos.append({"acao": "fazer o lab", "dominio": d["nome"], **l})
    base = [d for d in diag["dominios"] if d["peso_prova"] == 0 and d["nome"].startswith("Base")]
    # A base (kubectl, YAML, Linux) vem antes de tudo se ainda não foi feita: sem ela os outros labs custam o dobro.
    antes = [{"acao": "fazer o lab", "dominio": d["nome"], **l} for d in base for l in d["nunca_abertos"]]
    return (antes + passos)[:limite]


def texto(diag):
    pct = lambda v: "  –" if v is None else f"{round(100 * v):3d}%"
    out = ["Diagnóstico de estudo", "=" * 21, ""]
    out.append(f"Labs corrigidos pelo menos uma vez: {diag['labs_feitos']} de {diag['labs_total']}")
    for m in diag["mocks"]:
        out.append(f"Mock {m['mock']}: nota {m['nota']}% na última correção ({m['tentativas']} correção(ões))")
    if diag["labs_feitos"] == 0 and not diag["mocks"]:
        out += ["", "Ainda não há correções registradas. Faça um lab (ambiente/cka lab 03) e corrija (ambiente/cka verificar 03):",
                "cada correção entra no histórico e este relatório passa a apontar as lacunas."]
    out += ["", f"{'Domínio':<42} {'Prova':>5} {'Labs':>7} {'1ª tent.':>8} {'Mocks':>6} {'Domínio':>8} {'Prioridade':>10}"]
    for d in diag["dominios"]:
        if d["nome"] == "Todos" and not d["labs_feitos"]:
            continue  # simulados do curso: só aparecem depois de feitos
        out.append(f"{d['nome'][:42]:<42} {str(d['peso_prova']) + '%' if d['peso_prova'] else '–':>5} "
                   f"{d['labs_feitos']:>3}/{d['labs_total']:<3} {pct(d['acerto_primeira']):>8} {pct(d['dominio_mocks']):>6} {pct(d['dominio']):>8} {d['prioridade']:>10}")
    out += ["", "Prioridade = peso do domínio na prova x o que falta dominar. É uma ordem de estudo, não uma previsão de nota."]

    lacunas = [d for d in diag["dominios"] if d["peso_prova"] and d["prioridade"] > 0][:3]
    if lacunas:
        out += ["", "Principais lacunas", "-" * 18]
    for d in lacunas:
        out += ["", f"{d['nome']} ({d['peso_prova']}% da prova; domínio atual {round(100 * d['dominio'])}%)"]
        erros = [e for e in d["erros"] if not e["resolvida"]] + [e for e in d["erros"] if e["resolvida"]]
        if erros:
            out.append("  Tarefas que você errou na primeira correção:")
            out += [f"    - {e['tarefa']} [{e['lab']}]{'' if e['resolvida'] else '  (ainda sem resolver)'}" for e in erros[:5]]
        if d["refazer"]:
            out.append("  Refazer: " + ", ".join(f"{l['lab']} (aula {l['aula']})" for l in d["refazer"][:6]))
        if d["nunca_abertos"]:
            out.append(f"  Ainda não abertos ({len(d['nunca_abertos'])}): " + ", ".join(l["lab"] for l in d["nunca_abertos"][:6])
                       + (" ..." if len(d["nunca_abertos"]) > 6 else ""))

    passos = proximos_passos(diag)
    if passos:
        out += ["", "Próximos passos sugeridos", "-" * 25]
        for i, p in enumerate(passos, 1):
            n = p["lab"].split("-")[0]
            out.append(f"  {i}. {p['acao'].capitalize()} {p['lab']}: {p['titulo']} (aula {p['aula']}, uns {p['duracao_min']} min)  ->  ambiente/cka lab {n}")
    return "\n".join(out)


def main():
    ap = argparse.ArgumentParser(description="Diagnóstico de estudo do curso.")
    ap.add_argument("--historico", default=os.path.join(os.environ.get("ALUNO_HOME", os.path.expanduser("~/cka")), ".historico.jsonl"))
    ap.add_argument("--json", action="store_true")
    a = ap.parse_args()
    labs, mocks = ler_curso()
    diag = diagnosticar(labs, mocks, ler_historico(pathlib.Path(a.historico)))
    diag["proximos_passos"] = proximos_passos(diag)
    print(json.dumps(diag, ensure_ascii=False, indent=2) if a.json else texto(diag))


if __name__ == "__main__":
    sys.exit(main())
