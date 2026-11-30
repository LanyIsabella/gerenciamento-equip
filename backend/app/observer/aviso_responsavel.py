"""Interessado que avisa o responsavel quando a manutencao e' encerrada.

Entrou sem alterar o arquivo de quem anuncia (avisos.py).
"""

from .avisos import ManutencaoEncerrada


class AvisarResponsavel:
    def atualizar(self, evento: ManutencaoEncerrada) -> None:
        print(
            f"[aviso para o responsável {evento.id_responsavel}] "
            f"Manutenção {evento.id_manutencao} encerrada."
        )
