# arquivo para leitura de configurações do sistema, como variáveis de ambiente, banco de dados, etc
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    database_url: str
    # Sem valor padrao: uma chave escrita no codigo seria publica.
    auth_secret: str
    # Endereco do app publicado, liberado no CORS. Vazio na maquina local.
    endereco_do_app: str = ""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
    )


settings = Settings()
