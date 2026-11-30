from datetime import date

from app.observer.avisos import (
    ManutencaoEncerrada,
    PublicadorManutencaoEncerrada,
)

from .historico import HistoricoDeEncerramentos
from .service import AtualizarManutencaoService


# ANTES - Facade (ilustração: este código não existiu no projeto)
#
# @router.patch("/{id_manutencao}/encerrar")
# def encerrar(id_manutencao, dados, usuario):
#     manutencao = manutencao_service.atualizar(
#         id_manutencao,
#         {"status": "Concluída", "data_conclusao": dados.data_conclusao},
#         usuario,
#     )
#     publicador.publicar(ManutencaoEncerrada(...))
#     historico.registrar(
#         manutencao.id, manutencao.id_equipamento, dados.data_conclusao
#     )
#     return manutencao
#
# Problema: a rota teria de conhecer cada peça e a ordem, e outro cliente teria
# de copiar a sequência. A operação de encerrar nasceu junto com a fachada
# (commit 53a3a99).
class EncerrarManutencaoFacade:
    """Coordena o encerramento da manutenção e a liberação do equipamento."""

    def __init__(
        self,
        manutencao_service: AtualizarManutencaoService,
        publicador: PublicadorManutencaoEncerrada,
        historico: HistoricoDeEncerramentos,
    ):
        self.manutencao_service = manutencao_service
        self.publicador = publicador
        self.historico = historico

    def executar(self, id_manutencao: int, data_conclusao: date, usuario_atual):
        manutencao = self.manutencao_service.atualizar(
            id_manutencao,
            {
                "status": "Concluída",
                "data_conclusao": data_conclusao,
            },
            usuario_atual,
        )

        self.publicador.publicar(
            ManutencaoEncerrada(
                id_manutencao=manutencao.id,
                id_equipamento=manutencao.id_equipamento,
                data_conclusao=data_conclusao,
                id_responsavel=usuario_atual.id,
            )
        )

        self.historico.registrar(
            manutencao.id, manutencao.id_equipamento, data_conclusao
        )

        return manutencao
