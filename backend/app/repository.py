from sqlalchemy.orm import Session


# ANTES - Repository (código real: antes do commit c0f65ff, equipamentos/repository.py)
#
# try:
#     self.session.add(equipamento)
#     self.session.commit()
#     self.session.refresh(equipamento)
# except Exception:
#     self.session.rollback()
#     raise
#
# Problema: cada repository repetia o mesmo controle de commit e rollback.
class RepositorioBase:
    def __init__(self, session: Session):
        self.session = session

    def _confirmar(self) -> None:
        try:
            self.session.commit()
        except Exception:
            self.session.rollback()
            raise
