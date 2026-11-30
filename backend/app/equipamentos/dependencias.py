from app.database import get_db
from app.repository_decorators import RepositorioComLog
from fastapi import Depends
from sqlalchemy.orm import Session

from .repository import EquipamentoRepository
from .service import (
    ApagarEquipamentoService,
    AtualizarEquipamentoService,
    BuscarEquipamentoService,
    CadastroEquipamentoService,
    ListarEquipamentosService,
)


# ANTES - Injeção de Dependência (ilustração: este código não existiu no projeto)
#
# @router.post("/")
# def criar(dados):
#     with SessionLocal() as session:
#         repositorio = EquipamentoRepository(session)
#         service = CadastroEquipamentoService(repositorio)
#         return service.cadastrar(usuario, **dados.model_dump())
#
# Problema: cada rota montaria a sessão, o repository e o service, e para trocar
# uma peça seria preciso editar todas.
def obter_repositorio(session: Session = Depends(get_db)) -> EquipamentoRepository:
    return RepositorioComLog(EquipamentoRepository(session))


def obter_service(
    repositorio: EquipamentoRepository = Depends(obter_repositorio),
) -> CadastroEquipamentoService:
    return CadastroEquipamentoService(repositorio)


def obter_service_listagem(repositorio: EquipamentoRepository = Depends(obter_repositorio)) -> ListarEquipamentosService:
    return ListarEquipamentosService(repositorio)


def obter_service_busca(repositorio: EquipamentoRepository = Depends(obter_repositorio)) -> BuscarEquipamentoService:
    return BuscarEquipamentoService(repositorio)


def obter_service_atualizacao(
    repositorio: EquipamentoRepository = Depends(obter_repositorio),
) -> AtualizarEquipamentoService:
    return AtualizarEquipamentoService(repositorio)


def obter_service_exclusao(repositorio: EquipamentoRepository = Depends(obter_repositorio)) -> ApagarEquipamentoService:
    return ApagarEquipamentoService(repositorio)
