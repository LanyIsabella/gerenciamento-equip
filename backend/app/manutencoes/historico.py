"""Historico de encerramentos: uma linha por manutencao encerrada."""

from datetime import date
from pathlib import Path

ARQUIVO = Path(__file__).resolve().parents[2] / "encerramentos.txt"


class HistoricoDeEncerramentos:
    def __init__(self, arquivo: Path = ARQUIVO):
        self.arquivo = arquivo

    def registrar(
        self, id_manutencao: int, id_equipamento: int, data_conclusao: date
    ) -> None:
        with self.arquivo.open("a", encoding="utf-8") as saida:
            saida.write(
                f"{data_conclusao.isoformat()};manutencao={id_manutencao};"
                f"equipamento={id_equipamento}\n"
            )
