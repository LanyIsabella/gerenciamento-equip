from datetime import date

from app.observer.aviso_responsavel import AvisarResponsavel
from app.observer.avisos import ManutencaoEncerrada, PublicadorManutencaoEncerrada


def test_publicador_avisa_o_responsavel(capsys):
    publicador = PublicadorManutencaoEncerrada([AvisarResponsavel()])

    publicador.publicar(ManutencaoEncerrada(9, 42, date(2026, 10, 21), 7))

    saida = capsys.readouterr().out
    assert "responsável 7" in saida
    assert "Manutenção 9 encerrada" in saida
