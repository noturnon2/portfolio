# Script Python que consome a BrasilAPI, valida e gera carga


import csv
import os
import re
import time
from datetime import datetime
import requests

ARQUIVO_ENTRADA = os.path.join("data", "entrada_cnpjs.csv")
PASTA_SAIDA = "csv_supabase_cnpj"
URL_BASE_API = "https://brasilapi.com.br"


def limpar_cnpj(cnpj_bruto):
    return re.sub(r"\D", "", str(cnpj_bruto or ""))


def validar_digitos_cnpj(cnpj):
    if len(cnpj) != 14 or cnpj == cnpj[0] * 14:
        return False

    def calcular_dv(fatia, pesos):
        soma = sum(int(digito) * peso for digito, peso in zip(fatia, pesos))
        resto = soma % 11
        return "0" if resto < 2 else str(11 - resto)

    pesos_1 = (5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2)
    pesos_2 = (6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2)

    dv1 = calcular_dv(cnpj[:12], pesos_1)
    dv2 = calcular_dv(cnpj[:12] + dv1, pesos_2)
    return cnpj[-2:] == dv1 + dv2


def executar_pipeline():
    if not os.path.exists(ARQUIVO_ENTRADA):
        print(f"Arquivo não encontrado: {ARQUIVO_ENTRADA}")
        return

    os.makedirs(PASTA_SAIDA, exist_ok=True)

    empresas = []
    socios = []
    logs = []

    with open(ARQUIVO_ENTRADA, mode="r", encoding="utf-8") as f:
        leitor = csv.DictReader(f)
        registros = list(leitor)

    print(f"Iniciando processamento de {len(registros)} registros via BrasilAPI...\n")

    for item in registros:
        cnpj_limpo = limpar_cnpj(item.get("cnpj"))
        agora_str = datetime.now().strftime("%Y-%m-%d %H:%M:%S")

        # Regra de negócio: valida dígito verificador antes de gastar requisição na API
        if not validar_digitos_cnpj(cnpj_limpo):
            print(f"[INVÁLIDO] CNPJ {cnpj_limpo} reprovado na validação local.")
            logs.append({
                "cnpj_consultado": cnpj_limpo[:20],
                "status_http": "",
                "resultado": "CNPJ_INVALIDO",
                "mensagem_detalhe": "Falha na validação de dígitos verificadores (Módulo 11).",
                "tempo_resposta_ms": 0,
                "data_execucao": agora_str,
            })
            continue

        inicio_req = time.time()
        try:
            resp = requests.get(f"{URL_BASE_API}/{cnpj_limpo}", timeout=10)
            latencia_ms = int((time.time() - inicio_req) * 1000)

            if resp.status_code == 200:
                dados = resp.json()
                print(f"[SUCESSO] {cnpj_limpo} -> {dados.get('razao_social')} ({latencia_ms} ms)")

                empresas.append({
                    "cnpj": cnpj_limpo,
                    "razao_social": dados.get("razao_social") or "",
                    "nome_fantasia": dados.get("nome_fantasia") or "",
                    "situacao_cadastral": dados.get("descricao_situacao_cadastral") or "DESCONHECIDA",
                    "data_inicio_atividade": dados.get("data_inicio_atividade") or "",
                    "cnae_fiscal": dados.get("cnae_fiscal") or "",
                    "cnae_fiscal_descricao": dados.get("cnae_fiscal_descricao") or "",
                    "porte": dados.get("porte") or "",
                    "natureza_juridica": dados.get("natureza_juridica") or "",
                    "capital_social": dados.get("capital_social") or 0,
                    "uf": dados.get("uf") or "",
                    "municipio": dados.get("municipio") or "",
                    "cep": limpar_cnpj(dados.get("cep")),
                    "logradouro": dados.get("logradouro") or "",
                    "ultima_atualizacao": agora_str,
                })

                # Extração do array aninhado QSA (Quadro de Sócios e Administradores)
                for socio in dados.get("qsa") or []:
                    socios.append({
                        "cnpj_empresa": cnpj_limpo,
                        "nome_socio": socio.get("nome_socio") or "",
                        "qualificacao_socio": socio.get("qualificacao_socio") or "",
                        "data_entrada_sociedade": socio.get("data_entrada_sociedade") or "",
                        "faixa_etaria": socio.get("faixa_etaria") or "",
                    })

                logs.append({
                    "cnpj_consultado": cnpj_limpo,
                    "status_http": 200,
                    "resultado": "SUCESSO",
                    "mensagem_detalhe": f"Cadastro enriquecido com {len(dados.get('qsa') or [])} sócios.",
                    "tempo_resposta_ms": latencia_ms,
                    "data_execucao": agora_str,
                })

            elif resp.status_code == 404:
                print(f"[404] CNPJ {cnpj_limpo} não localizado na base da Receita.")
                logs.append({
                    "cnpj_consultado": cnpj_limpo,
                    "status_http": 404,
                    "resultado": "NAO_ENCONTRADO",
                    "mensagem_detalhe": "CNPJ não encontrado na base pública.",
                    "tempo_resposta_ms": latencia_ms,
                    "data_execucao": agora_str,
                })
            else:
                print(f"[HTTP {resp.status_code}] Erro ao consultar {cnpj_limpo}.")
                logs.append({
                    "cnpj_consultado": cnpj_limpo,
                    "status_http": resp.status_code,
                    "resultado": "ERRO_API",
                    "mensagem_detalhe": f"Resposta inesperada da API: HTTP {resp.status_code}",
                    "tempo_resposta_ms": latencia_ms,
                    "data_execucao": agora_str,
                })

        except requests.RequestException as exc:
            latencia_ms = int((time.time() - inicio_req) * 1000)
            print(f"[EXCEÇÃO] Falha de conexão para {cnpj_limpo}: {exc}")
            logs.append({
                "cnpj_consultado": cnpj_limpo,
                "status_http": "",
                "resultado": "ERRO_API",
                "mensagem_detalhe": str(exc)[:250],
                "tempo_resposta_ms": latencia_ms,
                "data_execucao": agora_str,
            })

        # Respeita intervalo entre requisições para evitar Rate Limit (HTTP 429)
        time.sleep(0.6)

    salvar_csv(
        os.path.join(PASTA_SAIDA, "empresas_enriquecidas.csv"),
        empresas,
        [
            "cnpj", "razao_social", "nome_fantasia", "situacao_cadastral",
            "data_inicio_atividade", "cnae_fiscal", "cnae_fiscal_descricao",
            "porte", "natureza_juridica", "capital_social", "uf", "municipio",
            "cep", "logradouro", "ultima_atualizacao",
        ],
    )

    salvar_csv(
        os.path.join(PASTA_SAIDA, "socios_empresas.csv"),
        socios,
        ["cnpj_empresa", "nome_socio", "qualificacao_socio", "data_entrada_sociedade", "faixa_etaria"],
    )

    salvar_csv(
        os.path.join(PASTA_SAIDA, "logs_integracao_api.csv"),
        logs,
        ["cnpj_consultado", "status_http", "resultado", "mensagem_detalhe", "tempo_resposta_ms", "data_execucao"],
    )

    print("\nPipeline finalizado! CSVs gerados na pasta:", PASTA_SAIDA)


def salvar_csv(caminho, linhas, colunas):
    with open(caminho, mode="w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=colunas)
        writer.writeheader()
        writer.writerows(linhas)


if __name__ == "__main__":
    executar_pipeline()
