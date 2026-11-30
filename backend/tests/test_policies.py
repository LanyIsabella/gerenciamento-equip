from types import SimpleNamespace

import pytest
from app.equipamentos.erros import ResponsavelEquipamentoInvalido
from app.manutencoes.erros import ResponsavelManutencaoInvalido
from app.permissoes import (
    CARGOS_DE_EQUIPAMENTO,
    CARGOS_DE_MANUTENCAO,
    exigir_cargo,
)
from app.usuarios.enums import CargoUsuario


@pytest.mark.parametrize(
    ("cargo", "permitido"),
    [
        (CargoUsuario.ADMINISTRADOR, True),
        (CargoUsuario.GERENTE, True),
        (CargoUsuario.TECNICO, False),
        (CargoUsuario.VISUALIZADOR, False),
    ],
)
def test_cargos_de_equipamentos(cargo, permitido):
    usuario = SimpleNamespace(cargo=cargo)
    if permitido:
        exigir_cargo(usuario, CARGOS_DE_EQUIPAMENTO, ResponsavelEquipamentoInvalido)
    else:
        with pytest.raises(ResponsavelEquipamentoInvalido):
            exigir_cargo(usuario, CARGOS_DE_EQUIPAMENTO, ResponsavelEquipamentoInvalido)


@pytest.mark.parametrize(
    ("cargo", "permitido"),
    [
        (CargoUsuario.ADMINISTRADOR, True),
        (CargoUsuario.GERENTE, False),
        (CargoUsuario.TECNICO, True),
        (CargoUsuario.VISUALIZADOR, False),
    ],
)
def test_cargos_de_manutencoes(cargo, permitido):
    usuario = SimpleNamespace(cargo=cargo)
    if permitido:
        exigir_cargo(usuario, CARGOS_DE_MANUTENCAO, ResponsavelManutencaoInvalido)
    else:
        with pytest.raises(ResponsavelManutencaoInvalido):
            exigir_cargo(usuario, CARGOS_DE_MANUTENCAO, ResponsavelManutencaoInvalido)
