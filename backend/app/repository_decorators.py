from __future__ import annotations

import logging
from typing import Any

logger = logging.getLogger(__name__)


# ANTES - Decorator (ilustração: este código não existiu no projeto)
#
# class EquipamentoRepository:
#     def buscar_por_id(self, id_equipamento):
#         logger.info("Repository.buscar_por_id")
#         return self.session.scalar(consulta)
#
#     def apagar(self, equipamento):
#         logger.info("Repository.apagar")
#         self.session.delete(equipamento)
#
# Problema: o log se repetiria em todos os métodos de todos os repositories, e
# para tirar o log seria preciso editar cada um.
class RepositorioComLog:
    """Decorator que registra a operação e repassa a chamada ao Repository."""

    def __init__(self, repositorio: object):
        self.repositorio = repositorio

    def __getattr__(self, nome: str) -> Any:
        membro = getattr(self.repositorio, nome)
        if not callable(membro):
            return membro

        def executar(*args: Any, **kwargs: Any) -> Any:
            logger.info("Repository.%s", nome)
            return membro(*args, **kwargs)

        return executar
