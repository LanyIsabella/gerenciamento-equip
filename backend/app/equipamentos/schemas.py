from datetime import date

from app.categoria.schemas import CategoriaResumo
from app.usuarios.schemas import UsuarioResumo
from app.validacao import validar_obrigatorio, validar_opcao, validar_tamanho_maximo
from pydantic import BaseModel, ConfigDict, field_validator

from .validadores import normalizar_patrimonio

STATUS_EQUIPAMENTO = ("Ativo", "Em Manutenção", "Inativo")


def _validar_patrimonio(valor: str | None):
    if valor is None:
        return valor
    valor = normalizar_patrimonio(validar_obrigatorio(valor, "patrimonio"))
    if valor == "PAT-":
        raise ValueError("patrimonio é obrigatório")
    return validar_tamanho_maximo(valor, "patrimonio", 50)


class EquipamentoCriar(BaseModel):
    nome: str
    descricao: str
    data_aquisicao: date
    patrimonio: str
    status: str
    id_categoria: int
    id_responsavel: int | None = None

    @field_validator("nome")
    @classmethod
    def validar_nome(cls, valor: str) -> str:
        valor = validar_obrigatorio(valor, "nome")
        return validar_tamanho_maximo(valor, "nome", 100)

    @field_validator("descricao")
    @classmethod
    def validar_descricao(cls, valor: str) -> str:
        return validar_obrigatorio(valor, "descricao")

    @field_validator("patrimonio")
    @classmethod
    def validar_patrimonio(cls, valor: str) -> str:
        return _validar_patrimonio(valor)

    @field_validator("status")
    @classmethod
    def validar_status(cls, valor: str) -> str:
        return validar_opcao(valor, "status", STATUS_EQUIPAMENTO)


class EquipamentoPublico(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    nome: str
    descricao: str
    data_aquisicao: date
    patrimonio: str
    status: str
    categoria: CategoriaResumo
    responsavel: UsuarioResumo


class EquipamentoResumo(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    nome: str
    patrimonio: str


class EquipamentoAtualizar(BaseModel):
    nome: str | None = None
    descricao: str | None = None
    data_aquisicao: date | None = None
    patrimonio: str | None = None
    status: str | None = None
    id_categoria: int | None = None
    id_responsavel: int | None = None

    @field_validator("nome")
    @classmethod
    def validar_nome(cls, valor: str | None) -> str | None:
        valor = validar_obrigatorio(valor, "nome")
        return validar_tamanho_maximo(valor, "nome", 100)

    @field_validator("descricao")
    @classmethod
    def validar_descricao(cls, valor: str | None) -> str | None:
        return validar_obrigatorio(valor, "descricao")

    @field_validator("patrimonio")
    @classmethod
    def validar_patrimonio(cls, valor: str | None) -> str | None:
        return _validar_patrimonio(valor)

    @field_validator("status")
    @classmethod
    def validar_status(cls, valor: str | None) -> str | None:
        return validar_opcao(valor, "status", STATUS_EQUIPAMENTO)
