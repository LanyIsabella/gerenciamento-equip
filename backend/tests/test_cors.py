from app.config import settings
from app.main import app
from fastapi.testclient import TestClient


def _pergunta_do_navegador(origem: str):
    return TestClient(app).options(
        "/equipamentos/",
        headers={"Origin": origem, "Access-Control-Request-Method": "GET"},
    )


def test_cors_libera_a_maquina_local():
    resposta = _pergunta_do_navegador("http://localhost:5000")

    assert resposta.headers["access-control-allow-origin"] == "http://localhost:5000"


def test_cors_recusa_endereco_desconhecido():
    assert settings.endereco_do_app == ""

    resposta = _pergunta_do_navegador("https://outro-site.example")

    assert "access-control-allow-origin" not in resposta.headers
