# Imagem da API. Quem constrói é o serviço de nuvem (Render).
FROM python:3.14-slim

WORKDIR /codigo

# Primeiro só a lista de pacotes: o Docker reaproveita esta etapa
# enquanto as dependências não mudarem.
COPY pyproject.toml poetry.lock README.md ./
RUN pip install --no-cache-dir poetry \
    && poetry config virtualenvs.create false \
    && poetry install --only main --no-root --no-interaction

COPY backend ./backend

# Ao ligar: aplica as migrações que faltam e sobe a API
# na porta que o serviço indicar. Nenhum segredo fica na imagem.
CMD ["sh", "-c", "alembic -c backend/alembic.ini upgrade head && uvicorn app.main:app --app-dir backend --host 0.0.0.0 --port ${PORT:-8000}"]
