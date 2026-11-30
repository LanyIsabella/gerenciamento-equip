"""Quem pode alterar cada entidade, por cargo."""

from app.usuarios.enums import CargoUsuario

CARGOS_DE_EQUIPAMENTO = frozenset({CargoUsuario.ADMINISTRADOR, CargoUsuario.GERENTE})
CARGOS_DE_MANUTENCAO = frozenset({CargoUsuario.ADMINISTRADOR, CargoUsuario.TECNICO})


def exigir_cargo(usuario, cargos_permitidos, recusa: type[Exception]) -> None:
    if usuario is None or usuario.cargo not in cargos_permitidos:
        raise recusa()
