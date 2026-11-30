# Diário de decisões — revisão do encontro de refatoração

## O que eu faria diferente hoje

### Validações de entrada

No início, a normalização do patrimônio foi colocada no service e o schema
importava essa função de lá. Hoje eu manteria regras de entrada próximas dos
validadores: o schema é o primeiro lugar que precisa delas e o service deve
coordenar o caso de uso. A decisão foi revista e registrada no commit
`refactor: centraliza validacoes de entrada`.

### Repositories

Eu teria extraído desde o começo o tratamento comum de `commit` e `rollback`.
Enquanto os repositories eram pequenos, a duplicação parecia aceitável, mas
ela faria qualquer ajuste transacional ser repetido em três arquivos. A nova
decisão foi criar uma base mínima, sem transformar o repository em uma camada
mais complexa do que o necessário.

### Dependências dos services

A injeção de `UsuarioRepository` nos services de equipamentos foi mantida por
inércia, mesmo sem uso. Hoje eu verificaria cada dependência antes de colocá-la
no construtor. A autorização já recebe o usuário atual e a política; portanto,
o repository de usuários não precisava ser carregado nesse fluxo.

## Limite mantido

Não ampliei o Factory Method, o Strategy ou o Facade durante este encontro.
Eles continuam aplicados nos pontos já documentados em `padroes/PADROES.md`.
O objetivo aqui foi pagar dívida técnica com passos pequenos e testes, sem
criar nova funcionalidade.

## Registro de adequação para Programação III

### Controller → Service → Repository

- **Problema:** o projeto precisava demonstrar que a API de equipamentos e manutenções não mistura HTTP, regra e persistência.
- **Decisão:** manter Controllers curtos, concentrar regras nos Services/políticas e deixar consultas nos Repositories.
- **Evidência:** `backend/app/equipamentos/controller.py`, `backend/app/manutencoes/controller.py`, Services e Repositories correspondentes.
- **Custo:** mais arquivos e dependências explícitas.
- **Consequência:** cada camada pode ser testada e alterada com menor impacto nas outras.

### Strategy nas políticas do domínio

- **Problema:** permissões de equipamentos e manutenções variam por cargo e não devem ficar espalhadas nos Controllers.
- **Decisão:** isolar as políticas em `PoliticaCriacaoEquipamento` e `PoliticaManutencao`.
- **Alternativas descartadas:** colocar `if` de cargo em cada endpoint ou Service.
- **Evidência:** `backend/app/equipamentos/policies.py`, `backend/app/manutencoes/policies.py` e `backend/tests/test_policies.py`.
- **Pendência:** registrar uma prova de extensão em que uma nova política seja adicionada sem editar o consumidor.

### Factory de regras de manutenção

- **Problema:** regras de preventiva e corretiva variam conforme o tipo da manutenção.
- **Decisão:** carregar regras de `manutencoes/regras.json` e selecionar a configuração por `FabricaPoliticaTipoManutencao`.
- **Alternativa descartada:** espalhar números e condições de cada tipo no Service.
- **Evidência:** `backend/app/manutencoes/regras.py` e `backend/app/manutencoes/regras.json`.
- **Evidência atualizada:** `FabricaPoliticaTipoManutencao` cria objetos concretos `RegrasManutencaoPreventiva` e `RegrasManutencaoCorretiva`; `backend/tests/test_manutencao_policies.py` verifica os tipos criados.
- **Revisão:** ver "Encontros 07 e 08", abaixo.

### Encontros 07 e 08 — Strategy e Factory Method nas regras de manutenção

- **Antes:** as classes de cada tipo estavam vazias e quem decidia era uma função com `if` sobre um dicionário de configuração:

```python
# policies.py
class RegrasManutencaoPreventiva(RegrasTipoManutencao):
    pass

# regras.py
if regras_tipo.get("exige_descricao", False) and not dados.get("descricao"):
    raise RegraManutencaoInvalida(...)
```

- **Depois:** em `manutencoes/regras.py`, cada tipo valida a manutenção do seu jeito (`validar`) e sabe se criar (`criar`). O service pede a regra e chama `validar`, sem saber qual classe respondeu:

```python
regras = FabricaPoliticaTipoManutencao.criar(self.regras, dados["tipo"])
regras.validar(dados)
```

- **O que ficou mais fácil:** a regra de cada tipo está num lugar só, e a da Corretiva não depende de um `if` genérico.
- **O que ficou mais complicado:** são duas classes parecidas, que repetem a leitura do custo mínimo e da data de conclusão.
- **Um `if` bastaria?** Com apenas dois tipos fixos, um `if` também resolveria. O ganho está em cada classe carregar só as chaves de que precisa.
- **Prova do Factory Method:** a Corretiva passou a nascer com a chave `exige_descricao`. A função que escolhe não mudou:

```text
 backend/app/manutencoes/regras.py         | 4 +++-
 backend/tests/test_manutencao_policies.py | 1 +
```

- **Prova de extensão do Strategy: pendente.** O sistema tem somente os tipos Preventiva e Corretiva. Criar um terceiro apenas para a prova seria código para um futuro que não chegou (encontro 15).

### Facade de encerramento

- **Problema:** encerrar uma manutenção altera a manutenção e o status do equipamento relacionado.
- **Decisão:** o Controller chama `EncerrarManutencaoFacade`, que coordena os Services sem receber regras HTTP.
- **Alternativa descartada:** fazer o Controller chamar diretamente dois Services.
- **Evidência:** `backend/app/manutencoes/facade.py`, `manutencoes/controller.py` e `manutencoes/dependencias.py`.
- **Consequência:** o fluxo de encerramento fica disponível por uma operação de domínio única.

### Padrões não aplicados

Observer foi aplicado ao evento real de encerramento de manutenção. O publicador notifica dois interessados: libera o equipamento relacionado e registra o encerramento no log. Composite e uma unidade transacional completa continuam não aplicados porque não há, no recorte atual, hierarquia de equipamentos ou uma operação que exija essas abstrações.

### Decorator para logging dos Repositories

- **Problema:** registrar operações de persistência diretamente em cada método dos Repositories misturaria observabilidade e acesso ao banco, além de exigir repetição.
- **Decisão:** criar `RepositorioComLog` em `backend/app/repository_decorators.py`. O Decorator guarda qualquer Repository, registra a operação chamada e repassa os mesmos argumentos e a mesma resposta.
- **Integração:** as dependências do FastAPI passam a montar os Repositories embrulhados. Services, Controllers e Repositories originais não precisam conhecer o logging.
- **Teste:** `backend/tests/test_repository_decorator.py` usa um Repository falso, verifica o log com `caplog` e confirma que a resposta original é preservada.
- **Troca da preocupação:** o logging pode ser removido ou substituído alterando apenas o ponto de montagem, sem editar os Repositories.

### Adapter no cliente Flutter — Encontro 13

- **Problema:** o aplicativo Flutter recebia mapas JSON da API de equipamentos e conhecia diretamente os nomes do contrato externo, como `data_aquisicao` e `id_categoria`. A conversão também estava distribuída entre o model e o repository.
- **Decisão:** criar `EquipamentoApiAdapter` em `flutter_app/lib/adapters/equipamento_api_adapter.dart`. Ele traduz respostas, filtros e dados de criação/edição da API para os modelos e contratos internos do aplicativo.
- **Integração:** `ApiEquipamentosRepository` injeta o Adapter e o utiliza nos fluxos de listagem, criação e atualização. Telas e Services continuam usando `Equipamento` e `EquipamentoInput` sem conhecer o JSON externo.
- **Teste:** `flutter_app/test/equipamento_api_adapter_test.dart` verifica a tradução da resposta, do payload de criação e dos filtros.
- **Evidência:** `git grep -n "data_aquisicao\|id_categoria" -- flutter_app/lib flutter_app/test` concentra os campos externos no Adapter e nos testes do contrato.
- **Troca da fonte:** se a API mudar os nomes ou o formato dos campos, somente o Adapter e seus testes devem ser ajustados; o domínio do Flutter e as telas permanecem com o mesmo contrato.
- **Limite:** o Adapter cobre o contrato de equipamentos nesta atividade. Autenticação e manutenções permanecem nos componentes existentes para não ampliar o escopo do encontro.

### Evidência de testes

A suíte Python deve ser executada com `poetry run pytest -q`. As regras de manutenção em `backend/app/manutencoes/regras.py` não acessam banco nem HTTP e têm testes dos dois lados de cada limite em `backend/tests/test_manutencao_regras.py`.

Prova do vermelho: ao trocar temporariamente `custo < custo_minimo` por `custo <= custo_minimo`, a suíte das regras produziu `5 failed, 6 passed` (entre eles `test_custo_no_limite_minimo_e_aceito`). Após a restauração, os 48 testes do backend voltaram a passar.
