# Padrões utilizados — Gerenciador de Equipamentos

Este documento registra os padrões identificados ou aplicados no domínio de usuários, categorias, equipamentos e manutenções.

## Padrões aplicados

| Padrão | Família | Problema resolvido | Onde está aplicado | Evidência |
|---|---|---|---|---|
| Strategy | Comportamental | Permite trocar uma regra sem editar o fluxo que a utiliza. | Regras de cada tipo de manutenção. | `backend/app/manutencoes/regras.py` e `backend/tests/test_manutencao_regras.py`. |
| Factory Method | Criacional | Cria a regra concreta de acordo com o tipo de manutenção sem espalhar condicionais. | Regras de manutenção preventiva e corretiva. | `FabricaPoliticaTipoManutencao`, `RegrasManutencaoPreventiva`, `RegrasManutencaoCorretiva` e `backend/tests/test_manutencao_policies.py`. |
| Facade | Estrutural | Esconde uma sequência de operações que envolve mais de uma entidade. | Encerramento de manutenção e liberação do equipamento relacionado. | `backend/app/manutencoes/facade.py` e `backend/tests/test_facade.py`. |
| Observer | Comportamental | Notifica interessados quando uma manutenção é encerrada sem acoplar o publicador aos tipos concretos. | Evento `ManutencaoEncerrada`. | `backend/app/observer/avisos.py`, `backend/app/observer/aviso_responsavel.py` e testes. |
| Adapter | Estrutural | Traduz o contrato externo da API sem expor nomes e formatos JSON ao restante do cliente. | Integração de equipamentos no Flutter. | `flutter_app/lib/adapters/equipamento_api_adapter.dart`, `flutter_app/lib/repositories/equipamentos_repository.dart` e `flutter_app/test/equipamento_api_adapter_test.dart`. |
| Decorator | Estrutural | Acrescenta comportamento sem alterar o componente embrulhado. | Logging das operações dos Repositories. | `backend/app/repository_decorators.py`, dependências dos módulos e `backend/tests/test_repository_decorator.py`. |
| Repository | Arquitetural | Isola consultas e persistência atrás de métodos orientados ao domínio. | Equipamentos, manutenções e usuários. | `backend/app/*/repository.py` e `backend/app/repository.py`. |
| Service Layer | Arquitetural | Mantém as regras de negócio fora dos Controllers e dos Repositories. | Casos de uso de equipamentos e manutenções. | `backend/app/equipamentos/service.py` e `backend/app/manutencoes/service.py`. |
| Injeção de Dependência | Idioma/framework | Entrega Services e Repositories prontos para cada fluxo. | Dependências do FastAPI com `Depends`. | `backend/app/*/dependencias.py`. |

### Adapter

O `EquipamentoApiAdapter` é a aplicação do Adapter no projeto. Ele fica entre o
`ApiEquipamentosRepository` e o contrato JSON externo da API. Por fora, oferece
os modelos e dados internos do Flutter; por dentro, conhece os nomes externos,
como `data_aquisicao` e `id_categoria`, além da estrutura dos objetos aninhados.

Essa decisão mantém as telas e os Services independentes do formato da API. Se
o fornecedor trocar nomes ou formatos, a alteração fica concentrada no Adapter
e em seus testes.

## Padrões dos frameworks (encontro 6)

### 1. Injeção de Dependência — o `Depends`

Onde: `backend/app/equipamentos/dependencias.py`.

```python
def obter_repositorio(session: Session = Depends(get_db)) -> EquipamentoRepository:
    return RepositorioComLog(EquipamentoRepository(session))
```

- **Problema que resolve:** a rota não monta a sessão, o repository nem o service; ela só declara o que precisa.
- **Sem ele:** cada rota montaria as peças. Para acrescentar o log (commit `dd45f80`), seria preciso editar todas as rotas; com o `Depends`, mudaram apenas os arquivos `dependencias.py`.
- **Por dentro:** o FastAPI chama a função a cada requisição, em `fastapi/dependencies/utils.py`, `solve_dependencies`.

### 2. Corrente de Responsabilidade — o tradutor de erros (GoF)

Onde: `backend/app/main.py`.

```python
@app.exception_handler(ErroDeDominio)
async def tratar_erro_de_dominio(_: Request, erro: ErroDeDominio):
    return JSONResponse(status_code=erro.status_code, content={"detail": erro.detail})
```

- **Problema que resolve:** a recusa sobe pela fila de tratadores até este elo, que a transforma em resposta HTTP num lugar só.
- **Sem ele:** cada rota teria um `try/except` para cada recusa. As recusas `CategoriaNaoEncontrada` e `EquipamentoComManutencao` entraram sem mudar nenhum controller.
- **Por dentro:** `starlette/middleware/exceptions.py` (`ExceptionMiddleware`) e `starlette/_exception_handler.py`.

### 3. Composite — o `include_router` (GoF)

Onde: `backend/app/main.py`.

```python
app.include_router(equipamentos_controller.router)
app.include_router(manutencoes_controller.router)
app.include_router(usuarios_controller.router)
```

- **Problema que resolve:** um grupo de rotas é incluído como se fosse uma coisa só.
- **Sem ele:** as 15 rotas das três entidades seriam declaradas no `main.py`.
- **Por dentro:** `fastapi/routing.py`, `include_router`.

## Como os padrões se relacionam

```text
Controller
  └── recebe a requisição e delega
      └── Service ou Facade
          ├── aplica regras
          ├── publica eventos quando necessário
          └── chama Repositories
              └── acessa SQLAlchemy/PostgreSQL
```

No encerramento de uma manutenção, a sequência é:

1. o Controller chama `EncerrarManutencaoFacade`;
2. a Facade atualiza a manutenção por meio do Service;
3. a Facade publica `ManutencaoEncerrada`;
4. `LiberarEquipamentoAoEncerrar` atualiza o equipamento;
5. `RegistrarEncerramentoNoLog` registra o evento;
6. `AvisarResponsavel` avisa o responsável;
7. a Facade grava uma linha no histórico (`HistoricoDeEncerramentos`).

## Padrões avaliados e não aplicados

| Padrão | Motivo da não aplicação atual |
|---|---|
| State | Os estados da manutenção ainda não possuem comportamentos complexos o suficiente para justificar classes separadas. |
| Unit of Work completo | A sessão do SQLAlchemy existe, mas os Repositories ainda confirmam suas próprias operações. |

Esses padrões não devem ser adicionados apenas para aumentar a lista. Qualquer aplicação futura deve responder a uma necessidade concreta do gerenciador.

## Critério de comprovação

Um padrão só é considerado aplicado quando há:

- problema concreto do domínio;
- localização no código;
- mudança ou comportamento observável;
- teste, diff ou histórico que comprove a decisão;
- justificativa do custo e do benefício.
