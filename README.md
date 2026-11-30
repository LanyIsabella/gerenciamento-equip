# EquipControl

Sistema básico para gerenciamento de equipamentos, usuários e manutenções.

## Pré-requisitos

- Python 3.14 ou superior;
- Poetry;
- PostgreSQL;
- Flutter SDK para executar o aplicativo;
- Chrome, emulador Android ou dispositivo conectado para executar o Flutter.

## 1. Configurar o PostgreSQL e o ambiente

Crie um banco PostgreSQL:

```sql
CREATE USER equipcontrol WITH PASSWORD 'sua_senha';
CREATE DATABASE gerenciamento_equip OWNER equipcontrol;
```

Copie `.env.example` para `.env` e ajuste os valores:

```env
DATABASE_URL=postgresql+psycopg://equipcontrol:sua_senha@localhost:5432/gerenciamento_equip
AUTH_SECRET=cole-aqui-uma-chave-longa-e-aleatoria
```

A `AUTH_SECRET` é obrigatória: sem ela a API não sobe. Para gerar uma:

```bash
python -c "import secrets; print(secrets.token_urlsafe(48))"
```

O arquivo `.env` não deve ser commitado.

## 2. Instalar e migrar o backend

Na raiz do projeto:

```bash
poetry install --no-root
poetry run alembic -c backend/alembic.ini upgrade head
poetry run alembic -c backend/alembic.ini check
```

O Alembic usa a mesma `DATABASE_URL` do backend. O relacionamento entre equipamentos e manutenções já está mapeado no SQLAlchemy com `ForeignKey` e `relationship`, e sua estrutura está registrada na migração inicial.

A migração seguinte insere as cinco categorias iniciais usadas pelo cadastro de equipamentos: máquinas pesadas, ferramentas elétricas, equipamentos de TI, veículos industriais e instrumentos de medição.

Para criar uma nova migração depois de alterar um model:

```bash
poetry run alembic -c backend/alembic.ini revision --autogenerate -m "descreva a alteração"
poetry run alembic -c backend/alembic.ini upgrade head
```

## 3. Executar a API

```bash
poetry run uvicorn app.main:app --app-dir backend --reload
```

Endereços:

- API: http://localhost:8000
- Swagger: http://localhost:8000/docs
- ReDoc: http://localhost:8000/redoc

O CORS está liberado para as portas locais usadas pelo desenvolvimento web e,
na nuvem, para o endereço informado em `ENDERECO_DO_APP`.

As mensagens do sistema (registro das operações e avisos de encerramento)
aparecem no terminal em que a API está rodando.

### Autenticação

Cadastre um usuário:

```http
POST /usuarios/
Content-Type: application/json

{
  "nome": "Usuário Teste",
  "email": "teste@exemplo.com",
  "senha": "senha123",
  "cargo": "administrador"
}
```

Faça login:

```http
POST /usuarios/login
Content-Type: application/json

{
  "email": "teste@exemplo.com",
  "senha": "senha123"
}
```

Use o `access_token` retornado como `Authorization: Bearer <token>`. O endpoint `GET /usuarios/eu` confirma o usuário autenticado.

Ao criar equipamentos ou manutenções, o responsável é definido automaticamente como o usuário logado. As listagens retornam somente os registros desse usuário.

### Equipamentos

```text
GET    /equipamentos/?busca=notebook&id_categoria=1&status=Ativo
POST   /equipamentos/
GET    /equipamentos/{id_equipamento}
PATCH  /equipamentos/{id_equipamento}
DELETE /equipamentos/{id_equipamento}
```

O parâmetro `busca` pesquisa por nome ou patrimônio. Também é possível filtrar por categoria e status.

Nome, descrição e patrimônio são obrigatórios; o status é `Ativo`, `Em Manutenção` ou `Inativo`.
Um equipamento com manutenções não pode ser excluído (409).

### Manutenções

```text
GET    /manutencoes/?tipo=Preventiva&status=Pendente
POST   /manutencoes/
GET    /manutencoes/{id_manutencao}
PATCH  /manutencoes/{id_manutencao}
PATCH  /manutencoes/{id_manutencao}/encerrar
DELETE /manutencoes/{id_manutencao}
```

Os tipos aceitos são `Preventiva` e `Corretiva`; o status é `Pendente`, `Em Andamento` ou `Concluída`.
O encerramento usa o Facade: atualiza a manutenção, avisa os interessados (o equipamento é liberado)
e grava uma linha em `backend/encerramentos.txt`.

As regras completas estão em [docs/regras-de-negocio.md](docs/regras-de-negocio.md).

## 4. Demonstrar a API pelo Swagger

1. Inicie a API com o comando acima.
2. Acesse http://localhost:8000/docs.
3. Execute `POST /usuarios/` para criar um usuário.
4. Execute `POST /usuarios/login` e copie o token.
5. Clique em **Authorize**, informe `Bearer <token>` e confirme.
6. Execute `GET /usuarios/eu`.
7. Teste os endpoints de equipamentos e manutenções.

## 5. Executar o aplicativo Flutter

O aplicativo fica em `flutter_app/` e está dividido em:

```text
flutter_app/lib/
├── models/
├── repositories/
├── screens/
├── services/
├── widgets/
└── routes.dart
```

As telas usam rotas nomeadas e as áreas protegidas passam pelo guarda de
rotas. A sessão fica no `Provider`, e o token é salvo pelo repositório de
`SharedPreferences`; ao recarregar a página, a sessão é restaurada quando o
token ainda é aceito pela API. O menu lateral permite acessar início, perfil,
equipamentos, manutenções e sair limpando a pilha de navegação e o
token persistido.

Na primeira execução:

```bash
cd flutter_app
flutter pub get
flutter create .
flutter run -d chrome
```

O comando `flutter create .` apenas adiciona os arquivos de plataforma do projeto caso eles ainda não existam.

Para um emulador Android, use:

```bash
flutter devices
flutter run -d <id-do-dispositivo>
```

O aplicativo usa `http://localhost:8000` como endereço da API. Para outro endereço, como o de um
emulador Android, informe-o ao rodar:

```bash
flutter run --dart-define=API_URL=http://10.0.2.2:8000
```

As listas mostram quatro estados (carregando, erro com **Tentar de novo**, lista vazia e lista),
pedem os dados de novo depois de cada operação e avisam o resultado em uma faixa verde ou vermelha.

As telas de listagem abrem o detalhe por rota nomeada, passando o identificador
do equipamento ou da manutenção em `arguments`. O detalhe faz uma nova busca
autenticada pelo id e trata carregamento, erro e tentativa novamente.

## 6. Testar o aplicativo

```bash
cd flutter_app
flutter test
```

Os testes usam um `FakeAuthRepository` e `SharedPreferences.setMockInitialValues`, portanto não dependem de uma API real nem de um aparelho. Eles verificam login, cadastro com entrada automática, armazenamento e restauração do token, expiração do token, erros de e-mail repetido/campo inválido, guarda de rotas, menu e logout, os quatro estados da lista,
a busca, o formulário e o diálogo de exclusão.

## 6.1. Testes do projeto

Os testes de endpoint usam um banco SQLite exclusivo em `backend/teste.db`, criado e limpo pela fixture de cada teste. Eles atravessam a API real pelo `TestClient`, sem iniciar `uvicorn` e sem abrir o banco de desenvolvimento.

Na raiz do projeto:

```bash
poetry run pytest
```

Para testar o aplicativo Flutter:

```bash
cd flutter_app
flutter test
```

Os dois comandos rodam sem API ligada, sem `flutter run` e sem navegador. O teste de widget usa uma resposta HTTP falsa, mas mantém a tela, o service, o repository e o `ApiClient` reais.

## 7. Checkpoint do encontro 13

O primeiro ciclo do aplicativo está organizado no checklist abaixo. Os exemplos da aula usam livros; neste projeto, a demonstração usa equipamentos e manutenções.

- [x] **Autenticação:** login, cadastro, sessão protegida e token enviado nos pedidos autenticados. Evidências: `lib/screens/login_screen.dart`, `lib/screens/register_screen.dart`, `lib/services/sessao_service.dart` e os repositories.
- [x] **CRUD:** o botão de novo equipamento/manutenção cria, o formulário reutilizado edita e o diálogo confirma a exclusão. Evidências: `lib/screens/equipamentos_screen.dart`, `lib/screens/manutencoes_screen.dart` e os formulários em `lib/widgets/`.
- [x] **Relacionamento com o usuário:** o backend define o responsável pelo usuário autenticado e as listagens respeitam o dono do registro. Evidências: services, `permissoes.py` e repositories em `backend/app/`.
- [x] **Validação nas duas pontas:** os formulários usam `validator` e a API retorna erros `422`/`409`, preservados pelo `ApiClient` e exibidos nos formulários.
- [x] **Busca e filtros:** a tela envia busca, categoria e status para a API; o parâmetro `busca` pesquisa por nome ou patrimônio, e o **x** do campo limpa a busca. Evidências: `lib/screens/equipamentos_screen.dart`, `lib/services/equipamentos_service.dart` e `lib/adapters/equipamento_api_adapter.dart`.
- [x] **Feedback visual:** criar, editar, excluir e encerrar exibem uma faixa verde no sucesso e vermelha no erro; a frase da API aparece no formulário ou na tela.

Para demonstrar o checkpoint, seguir a ordem: entrar, criar, editar, buscar, provocar uma recusa da API, excluir confirmando o diálogo e sair. A entrega deve conter o link deste repositório e, na pasta `flutter_app/`, o comando `flutter test` deve terminar com toda a suíte aprovada.

## 8. Publicar na nuvem (Render)

Crie os serviços nesta ordem, no plano gratuito:

| Ordem | Serviço | Configuração |
|---|---|---|
| 1 | Postgres | copie o endereço interno |
| 2 | Web Service (a API) | linguagem Docker, Root Directory vazio (o `Dockerfile` fica na raiz) |
| 3 | Static Site (o app) | Root Directory `flutter_app`, Publish Directory `build/web` |

Variáveis de ambiente:

| Serviço | Variável | Valor |
|---|---|---|
| API | `DATABASE_URL` | o endereço do banco, começando com `postgresql+psycopg://` |
| API | `AUTH_SECRET` | uma chave longa, gerada para a nuvem |
| API | `ENDERECO_DO_APP` | o endereço do app, sem barra no fim |
| App | `API_URL` | o endereço da API, sem barra no fim |

Build Command do app:

```bash
git clone https://github.com/flutter/flutter.git -b stable --depth 1 sdk && sdk/bin/flutter build web --dart-define=API_URL=$API_URL
```

Ao ligar, o contêiner da API aplica as migrações e sobe o servidor. No plano
gratuito a API dorme após 15 minutos sem uso (o primeiro acesso leva cerca de
1 minuto) e o banco expira 30 dias depois de criado.

## Estrutura principal

```text
backend/       API FastAPI, models, services, repositories e Alembic
flutter_app/   aplicativo Flutter em camadas
prototipo/     protótipo React original
padroes/       catálogo dos padrões aplicados
Dockerfile     imagem da API para a nuvem
```

## Documentação

- [Ficha do projeto](docs/projeto.md): recorte, usuários, entidades, telas e fluxos do EquipControl.
- [Regras de negócio](docs/regras-de-negocio.md): regras identificadas e seu estado de implementação.
- [Catálogo de padrões](padroes/CATALOGO.md): padrões aplicados, parciais e não aplicáveis ao domínio.
- [Padrões utilizados](padroes/PADROES.md): onde cada padrão está e o problema que resolve.
- [Diário de decisões](docs/DIARIO.md): decisões, custos, alternativas e evidências das refatorações.


## Encontro de refatoração

Usei estas seis perguntas na varredura do próprio código:

1. Qual é a responsabilidade principal deste trecho?
2. Existe lógica duplicada em outro lugar?
3. Há dependências ou parâmetros que não são usados?
4. O tamanho e a complexidade dificultam a leitura ou a mudança?
5. O nome e o contrato deixam o comportamento claro?
6. Existe um teste que protege o comportamento antes da mudança?

### Cheiro 1 — validação duplicada e regra na camada errada

O que doía: os schemas repetiam as mesmas validações de tamanho para criação
e atualização, e `normalizar_patrimonio` ficava no service mesmo sendo usada
durante a validação do schema.

Antes:

```python
if len(valor) > 50:
    raise ValueError("patrimonio deve ter no máximo 50 caracteres")
```

Depois:

```python
return validar_tamanho_maximo(valor, "patrimonio", 50)
```

`validar_tamanho_maximo` ficou em `backend/app/validacao.py`, e a normalização
foi para `backend/app/equipamentos/validadores.py`. A suíte de caracterização
foi executada antes e depois com `poetry run pytest -q` e permaneceu verde.

### Cheiro 2 — transação duplicada nos repositories

O que doía: equipamentos, manutenções e usuários repetiam o mesmo bloco de
`commit`, `rollback` e propagação da exceção. Uma mudança nessa política de
transação precisaria ser feita em três lugares.

Antes:

```python
try:
    self.session.commit()
except Exception:
    self.session.rollback()
    raise
```

Depois:

```python
self._confirmar()
```

O comportamento comum foi extraído para `RepositorioBase._confirmar`, usado
pelos três repositories. O teste de falha de commit passou com 3 testes verdes
antes e depois da alteração.

### Cheiro 3 — dependência morta nos services de equipamentos

O que doía: `CadastroEquipamentoService` e `AtualizarEquipamentoService`
recebiam `UsuarioRepository`, mas não consultavam esse objeto. A dependência
aparecia também nas factories do FastAPI e no Facade, aumentando o acoplamento
sem acrescentar comportamento.

Antes:

```python
def __init__(self, repositorio, usuario_repositorio, politica=None):
    self.repositorio = repositorio
    self.usuario_repositorio = usuario_repositorio
```

Depois:

```python
def __init__(self, repositorio):
    self.repositorio = repositorio
```

No encontro 15 o parâmetro `politica`, que existia nessa assinatura, também saiu:
a verificação de cargo virou a função `exigir_cargo`, em `backend/app/permissoes.py`.

As dependências do FastAPI e a criação do service no Facade agora entregam
somente o repository usado. O teste do fluxo de cadastro e alteração passou
com 4 testes verdes antes e depois.

### Rede de segurança

Os testes Python ficam em `backend/tests/` e são executados com:

```bash
poetry run pytest -q
```

Cada refatoração foi feita com a suíte verde antes e depois, sem adicionar
funcionalidade ao domínio.
