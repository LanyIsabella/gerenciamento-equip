from datetime import date

import pytest
from app.manutencoes.erros import RegraManutencaoInvalida
from app.manutencoes.regras import FabricaPoliticaTipoManutencao

REGRAS_PREVENTIVA = {
    "custo_minimo": 100,
    "exige_data_conclusao_ao_concluir": True,
}

REGRAS_CORRETIVA = {
    "custo_minimo": 50,
    "exige_descricao": True,
}


def dados_base(**alteracoes):
    dados = {
        "tipo": "Preventiva",
        "status": "Pendente",
        "custo": 100,
        "data_abertura": date(2026, 10, 1),
        "data_conclusao": None,
        "descricao": "Revisão do equipamento",
    }
    dados.update(alteracoes)
    return dados


def validar(dados, valores):
    config = {"manutencoes": {"tipos": {dados["tipo"]: valores}}}
    FabricaPoliticaTipoManutencao.criar(config, dados["tipo"]).validar(dados)


def test_custo_no_limite_minimo_e_aceito():
    validar(dados_base(custo=100), REGRAS_PREVENTIVA)


def test_custo_abaixo_do_limite_e_rejeitado():
    with pytest.raises(RegraManutencaoInvalida):
        validar(dados_base(custo=99), REGRAS_PREVENTIVA)


def test_custo_nulo_e_rejeitado():
    with pytest.raises(RegraManutencaoInvalida):
        validar(dados_base(custo=None), REGRAS_PREVENTIVA)


def test_data_de_conclusao_no_dia_da_abertura_e_aceita():
    validar(dados_base(data_conclusao=date(2026, 10, 1)), REGRAS_PREVENTIVA)


def test_data_de_conclusao_nao_pode_ser_anterior_a_abertura():
    with pytest.raises(RegraManutencaoInvalida):
        validar(dados_base(data_conclusao=date(2026, 9, 30)), REGRAS_PREVENTIVA)


def test_manutencao_concluida_com_data_de_conclusao_e_aceita():
    validar(
        dados_base(status="Concluída", data_conclusao=date(2026, 10, 2)),
        REGRAS_PREVENTIVA,
    )


def test_manutencao_concluida_exige_data_de_conclusao():
    with pytest.raises(RegraManutencaoInvalida):
        validar(dados_base(status="Concluída"), REGRAS_PREVENTIVA)


def test_corretiva_com_descricao_e_aceita():
    validar(
        dados_base(tipo="Corretiva", custo=50, descricao="Motor não liga"),
        REGRAS_CORRETIVA,
    )


def test_corretiva_exige_descricao():
    with pytest.raises(RegraManutencaoInvalida):
        validar(
            dados_base(tipo="Corretiva", custo=50, descricao=""),
            REGRAS_CORRETIVA,
        )


def test_preventiva_nao_exige_descricao():
    validar(dados_base(descricao=""), REGRAS_PREVENTIVA)


def test_tipo_desconhecido_e_recusado():
    config = {"manutencoes": {"tipos": {}}}

    with pytest.raises(RegraManutencaoInvalida):
        FabricaPoliticaTipoManutencao.criar(config, "Outro")
