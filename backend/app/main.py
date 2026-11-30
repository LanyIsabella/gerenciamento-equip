import logging

# Importa os modelos para registrar todos os relacionamentos no SQLAlchemy.
from app.categoria.models import Categoria  # noqa: F401
from app.equipamentos.models import Equipamento  # noqa: F401
from app.manutencoes.models import Manutencao  # noqa: F401
from app.usuarios.models import Usuario  # noqa: F401
from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from .config import settings
from .equipamentos import controller as equipamentos_controller
from .erros import ErroDeDominio
from .manutencoes import controller as manutencoes_controller
from .usuarios import controller as usuarios_controller

# Mostra no terminal as mensagens do sistema (Decorator de log e Observer).
logging.basicConfig(format="%(levelname)s %(name)s: %(message)s")
logging.getLogger("app").setLevel(logging.INFO)

app = FastAPI(
    title="EquipControl",
    version="1.0.0",
    description="API para gerenciar equipamentos e suas manutenções.",
)


# ANTES - Corrente de Responsabilidade (código real: antes do commit 826fe02, manutencoes/erros.py)
#
# class ManutencaoNaoEncontrada(HTTPException):
#     def __init__(self):
#         super().__init__(
#             status_code=status.HTTP_404_NOT_FOUND,
#             detail="Manutenção não encontrada",
#         )
#
# Problema: cada erro do negócio era um erro do FastAPI. Agora um único elo da
# fila traduz ErroDeDominio em resposta HTTP.
@app.exception_handler(ErroDeDominio)
async def tratar_erro_de_dominio(_: Request, erro: ErroDeDominio):
    return JSONResponse(status_code=erro.status_code, content={"detail": erro.detail})


@app.get("/", tags=["Sistema"])
def raiz():
    return {"sistema": "EquipControl", "status": "online"}

app.add_middleware(
    CORSMiddleware,
    allow_origins=[settings.endereco_do_app],
    allow_origin_regex=r"https?://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)
# ANTES - Composite (código real: commit ee45d6a, main.py)
#
# @app.get("/")
# def raiz_projeto():
#     return {"message": "Bem-vindo ao Gerenciador de Equipamentos!"}
#
# @app.get("/equipamentos")
# def listar_equipamentos():
#     return [...]
#
# Problema: as rotas eram declaradas uma a uma no main.py, que cresceria a cada
# entidade.
app.include_router(equipamentos_controller.router)
app.include_router(manutencoes_controller.router)
app.include_router(usuarios_controller.router)
