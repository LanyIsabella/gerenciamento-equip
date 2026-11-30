from __future__ import annotations

from typing import TYPE_CHECKING

from app.usuarios.enums import CargoUsuario

from .erros import ResponsavelManutencaoInvalido

if TYPE_CHECKING:
    from app.usuarios.models import Usuario


# Código anterior, antes da Strategy:
#
# def cadastrar(self, dados, usuario_atual):
#     if usuario_atual is None or usuario_atual.cargo not in {
#         CargoUsuario.ADMINISTRADOR,
#         CargoUsuario.TECNICO,
#     }:
#         raise ResponsavelManutencaoInvalido()
#     return self.repositorio.cadastrar(dados)
#
# A autorização ficava acoplada ao caso de uso. Isso não era funcional para
# vários fluxos de manutenção, pois a mesma regra precisaria ser copiada em
# cadastro, atualização e outros consumidores.
class PoliticaManutencao:
    """Strategy de autorização por cargo para manutenções."""

    CARGOS_PERMITIDOS = frozenset(
        {
            CargoUsuario.ADMINISTRADOR,
            CargoUsuario.TECNICO,
        }
    )

    def validar(self, usuario: Usuario | None) -> None:
        if usuario is None or usuario.cargo not in self.CARGOS_PERMITIDOS:
            raise ResponsavelManutencaoInvalido()
