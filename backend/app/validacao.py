from enum import Enum


def validar_tamanho_maximo(valor, campo: str, limite: int):
    if valor is None:
        return valor

    texto = valor.value if isinstance(valor, Enum) else valor
    if len(texto) > limite:
        raise ValueError(f"{campo} deve ter no máximo {limite} caracteres")
    return valor


def validar_obrigatorio(valor: str | None, campo: str):
    """Recusa texto vazio. None passa: significa campo não enviado na edição."""
    if valor is None:
        return valor

    texto = valor.strip()
    if not texto:
        raise ValueError(f"{campo} é obrigatório")
    return texto


def validar_opcao(valor: str | None, campo: str, opcoes: tuple[str, ...]):
    if valor is not None and valor not in opcoes:
        raise ValueError(f"{campo} deve ser um destes: {', '.join(opcoes)}")
    return valor
