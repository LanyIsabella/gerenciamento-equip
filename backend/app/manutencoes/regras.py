"""Regras de cada tipo de manutenção.

Strategy: cada tipo valida a manutenção do seu jeito.
Factory Method: cada tipo sabe se criar a partir do regras.json.

Nada aqui acessa banco ou HTTP: recebe os dados e aceita ou recusa.
"""

from __future__ import annotations

import json
from dataclasses import dataclass
from datetime import date
from pathlib import Path

from .enums import TipoManutencao
from .erros import RegraManutencaoInvalida


def _validar_custo(dados: dict, custo_minimo: float) -> None:
    if "custo" in dados and dados["custo"] is None:
        raise RegraManutencaoInvalida("O custo da manutenção não pode ser nulo")

    custo = dados.get("custo")
    if custo is not None and custo < custo_minimo:
        raise RegraManutencaoInvalida(
            "O custo da manutenção não pode ser inferior ao mínimo permitido"
        )


def _validar_datas(dados: dict, exige_data_conclusao: bool) -> None:
    data_abertura: date | None = dados.get("data_abertura")
    data_conclusao: date | None = dados.get("data_conclusao")
    if data_abertura and data_conclusao and data_conclusao < data_abertura:
        raise RegraManutencaoInvalida(
            "A data de conclusão não pode ser anterior à data de abertura"
        )

    if dados.get("status") == "Concluída" and exige_data_conclusao and not data_conclusao:
        raise RegraManutencaoInvalida("Manutenção concluída exige data de conclusão")


# ANTES - Strategy (código real: commit 99e4534, manutencoes/regras.py)
#
# def validar_regras_manutencao(dados, regras_tipo):
#     ...
#     if regras_tipo.get("exige_descricao", False) and not dados.get("descricao"):
#         raise RegraManutencaoInvalida(
#             "Manutenção corretiva exige uma descrição do problema"
#         )
#
# Problema: uma função só decidia tudo, com if sobre um dicionário, e as classes
# de cada tipo existiam vazias.
class RegrasTipoManutencao:
    """O contrato: toda regra de tipo sabe se criar e validar uma manutenção."""

    @classmethod
    def criar(cls, valores: dict) -> RegrasTipoManutencao:
        raise NotImplementedError

    def validar(self, dados: dict) -> None:
        raise NotImplementedError


@dataclass(frozen=True)
class RegrasManutencaoPreventiva(RegrasTipoManutencao):
    custo_minimo: float
    exige_data_conclusao: bool

    @classmethod
    def criar(cls, valores: dict) -> RegrasManutencaoPreventiva:
        return cls(
            custo_minimo=valores.get("custo_minimo", 0),
            exige_data_conclusao=valores.get("exige_data_conclusao_ao_concluir", False),
        )

    def validar(self, dados: dict) -> None:
        _validar_custo(dados, self.custo_minimo)
        _validar_datas(dados, self.exige_data_conclusao)


@dataclass(frozen=True)
class RegrasManutencaoCorretiva(RegrasTipoManutencao):
    custo_minimo: float
    exige_data_conclusao: bool
    exige_descricao: bool

    @classmethod
    def criar(cls, valores: dict) -> RegrasManutencaoCorretiva:
        return cls(
            custo_minimo=valores.get("custo_minimo", 0),
            exige_data_conclusao=valores.get("exige_data_conclusao_ao_concluir", False),
            exige_descricao=valores.get("exige_descricao", False),
        )

    def validar(self, dados: dict) -> None:
        _validar_custo(dados, self.custo_minimo)
        _validar_datas(dados, self.exige_data_conclusao)
        if self.exige_descricao and not dados.get("descricao"):
            raise RegraManutencaoInvalida(
                "Manutenção corretiva exige uma descrição do problema"
            )


# ANTES - Factory Method (código real: commit 99e4534, manutencoes/policies.py)
#
# class RegrasTipoManutencao:
#     valores: dict
#
#     @classmethod
#     def criar(cls, valores):
#         return cls(valores=dict(valores))
#
# class RegrasManutencaoPreventiva(RegrasTipoManutencao):
#     pass
#
# class RegrasManutencaoCorretiva(RegrasTipoManutencao):
#     pass
#
# Problema: todas as classes nasciam do mesmo jeito, guardando um dicionário
# solto; nenhuma sabia de quais dados precisava.
class FabricaPoliticaTipoManutencao:
    """Só escolhe a classe do tipo e pede que ela se crie."""

    TIPOS = {
        TipoManutencao.PREVENTIVA.value: RegrasManutencaoPreventiva,
        TipoManutencao.CORRETIVA.value: RegrasManutencaoCorretiva,
    }

    @classmethod
    def criar(cls, regras: dict, tipo: TipoManutencao | str) -> RegrasTipoManutencao:
        tipo_valor = tipo.value if isinstance(tipo, TipoManutencao) else tipo
        classe = cls.TIPOS.get(tipo_valor)
        if classe is None:
            raise RegraManutencaoInvalida("Tipo de manutenção desconhecido")
        return classe.criar(regras["manutencoes"]["tipos"][tipo_valor])


def carregar_regras() -> dict:
    caminho = Path(__file__).with_name("regras.json")
    with caminho.open(encoding="utf-8") as arquivo:
        return json.load(arquivo)
