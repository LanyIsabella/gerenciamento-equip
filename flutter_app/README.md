# EquipControl Flutter

Aplicativo Flutter do EquipControl, cliente do sistema de gerenciamento de
equipamentos e manutenções.

## Executar

Na pasta `flutter_app/`:

```bash
flutter pub get
flutter run -d chrome
```

Para executar no Edge ou Windows, use um dispositivo disponível em
`flutter devices`.

## Organização

- `screens/`: login, cadastro, painel, perfil, equipamentos e manutenções;
- `services/`: sessão, API e estado de equipamentos/manutenções;
- `adapters/`: tradução do contrato de equipamentos da API;
- `data/`: formatação de datas e validadores dos formulários;
- `repositories/`: autenticação, equipamentos, manutenções e persistência do token;
- `models/`: usuário, equipamento e manutenção;
- `widgets/`: shell visual, status, avisos, estados das listas e formulários;
- `routes.dart`: rotas nomeadas e áreas protegidas.

Os cargos disponíveis são Administrador, Gerente, Técnico e Visualizador. O
administrador gerencia equipamentos e manutenções; o gerente gerencia
equipamentos; o técnico gerencia manutenções; e o visualizador apenas consulta.

As telas de equipamentos e manutenções consomem a API pelos repositories,
enviando o token no cabeçalho `Authorization`. Os filtros são convertidos nos
parâmetros da API e as ações de criar, editar, excluir e encerrar usam os
endpoints correspondentes.

O token é persistido com `SharedPreferences`. Por padrão o aplicativo usa a API em
`http://localhost:8000`; outro endereço é informado ao rodar ou construir:

```bash
flutter run -d chrome --dart-define=API_URL=http://endereco-da-api
```

## Testes

```bash
 flutter test
```

Os testes cobrem o contrato HTTP, o adaptador, os services, os quatro estados da
lista de equipamentos, os formulários, o diálogo de exclusão, a restauração da
sessão, o guarda de rotas e o logout.
