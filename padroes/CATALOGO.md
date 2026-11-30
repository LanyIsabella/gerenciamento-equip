# Catálogo de padrões — Gerenciador de Equipamentos

Este arquivo acompanha a aplicação dos padrões no domínio de equipamentos e manutenções. A coluna “Já usei? Onde?” só deve ser marcada quando houver código, teste, diff ou decisão documentada que comprove o uso.

| Padrão | Família | Que problema resolve | Onde caberia no meu projeto | Já usei? Onde? |
|---|---|---|---|---|
| Camadas | Arquitetural | Separa o sistema por responsabilidade: HTTP, regra e dados. | Rotas de equipamentos, manutenções e usuários. | Sim. `controller.py`, `service.py` e `repository.py` de cada entidade. |
| Strategy | Comportamental | Permite trocar uma regra sem editar o fluxo que a utiliza. | Regras por tipo de manutenção. | Sim. `backend/app/manutencoes/regras.py`; prova de extensão pendente (ver diário). |
| Factory Method | Criacional | Separa a escolha de uma implementação da forma de criação. | Criação das regras de preventiva e corretiva a partir de `regras.json`. | Sim. `FabricaPoliticaTipoManutencao` em `backend/app/manutencoes/regras.py`. |
| Facade | Estrutural | Esconde uma sequência de operações atrás de uma chamada. | Encerramento de manutenção. | Sim. `backend/app/manutencoes/facade.py`, `EncerrarManutencaoFacade`. |
| Observer | Comportamental | Avisa interessados sem que quem anuncia os conheça. | Encerramento de manutenção. | Sim. `backend/app/observer/avisos.py` e `aviso_responsavel.py`. |
| Adapter | Estrutural | Traduz um contrato externo sem espalhar detalhes de integração. | Respostas, filtros e payloads da API de equipamentos no aplicativo Flutter. | Sim. `flutter_app/lib/adapters/equipamento_api_adapter.dart`. |
| Decorator | Estrutural | Acrescenta logging sem alterar o Repository original. | Operações dos Repositories montados pelas dependências do FastAPI. | Sim. `backend/app/repository_decorators.py`. |
| Repository | Arquitetural | Isola persistência e oferece métodos orientados ao domínio. | CRUD e filtros de equipamentos, manutenções e usuários. | Sim. Repositories específicos do backend. |

## Padrões reconhecidos pelo stack

| Padrão | Onde aparece | Situação |
|---|---|---|
| Injeção de Dependência | `Depends` nos módulos `dependencias.py`. | Atendido e testável. |
| Corrente de Responsabilidade | `exception_handler` de `ErroDeDominio` em `backend/app/main.py`. | Atendido (ver `PADROES.md`). |
| Composite | `include_router` em `backend/app/main.py`. | Atendido (ver `PADROES.md`). |
| Unit of Work | Ciclo de vida da `Session` em `database.py`. | Parcial: não é uma unidade transacional completa para todo caso multi-entidade. |

## O que saiu do controller (encontro 3)

Antes: `backend/app/equipamentos/controller.py` no commit `60e83f1`, com uma lista em memória dentro do próprio arquivo.

| Responsabilidade que estava no controller | Para onde foi |
|---|---|
| Guardar os equipamentos (lista `equipamentos`) | `equipamentos/repository.py`, no PostgreSQL |
| Gerar o identificador (`len(equipamentos) + 1`) | Banco de dados (chave primária) |
| Procurar por id com um `for` | `EquipamentoRepository.buscar_por_id` |
| Atualizar e remover itens da lista | `EquipamentoRepository.atualizar` e `apagar` |
| Decidir que o equipamento não existe (404) | O service levanta `EquipamentoNaoEncontrado`; o `main.py` traduz para HTTP |

Corpo de cada handler, antes e depois:

| Handler | Linhas antes | Depois |
|---|---|---|
| `criar` | 3 | 1 instrução |
| `buscar` | 4 | 1 instrução |
| `atualizar` | 5 | 1 instrução |
| `apagar` | 5 | 2 instruções |

## Critério

Não criar padrões apenas para preencher o catálogo. Uma aplicação nova precisa nascer de uma necessidade real de equipamentos, categorias, usuários ou manutenções.

O Adapter foi aplicado para isolar o contrato externo da API de equipamentos,
mantendo o restante do aplicativo dependente apenas dos modelos internos.
