import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:equip_control_app/models/cargo_usuario.dart';
import 'package:equip_control_app/models/equipamento.dart';
import 'package:equip_control_app/models/usuario.dart';
import 'package:equip_control_app/repositories/equipamentos_repository.dart';
import 'package:equip_control_app/screens/equipamentos_screen.dart';
import 'package:equip_control_app/services/api_client.dart';
import 'package:equip_control_app/services/equipamentos_service.dart';
import 'package:equip_control_app/services/sessao_service.dart';

import 'fake_auth_repository.dart';

const torno = Equipamento(
  id: 1,
  nome: 'Torno CNC',
  descricao: 'Equipamento de produção',
  dataAquisicao: '2025-01-01',
  patrimonio: 'PAT-1',
  status: 'Ativo',
  categoria: CategoriaResumo(id: 1, nome: 'Máquinas Pesadas'),
  responsavel: UsuarioResumo(id: 1, nome: 'Ana', cargo: 'administrador'),
);

/// Entra como administrador, que pode criar, editar e excluir.
class AdministradorFake extends FakeAuthRepository {
  @override
  Future<Usuario> buscarUsuarioAtual(String token) async {
    return const Usuario(
      id: 1,
      nome: 'Ana',
      email: 'ana@exemplo.com',
      cargo: CargoUsuario.administrador,
      ativo: true,
    );
  }
}

class RepositorioFalso implements EquipamentosRepository {
  List<Equipamento> itens = [torno];
  String? falhaAoListar;
  String? recusaAoSalvar;
  Completer<void>? espera;
  final buscas = <String>[];
  final excluidos = <int>[];

  @override
  Future<List<Equipamento>> listar({
    String? busca,
    int? idCategoria,
    String? status,
  }) async {
    buscas.add(busca ?? '');
    if (espera != null) await espera!.future;
    if (falhaAoListar != null) throw ApiException(falhaAoListar!, 500);
    return itens
        .where((item) => item.nome.contains(busca ?? ''))
        .toList(growable: false);
  }

  @override
  Future<Equipamento> criar(EquipamentoInput dados) async {
    if (recusaAoSalvar != null) throw ApiException(recusaAoSalvar!, 409);
    return torno;
  }

  @override
  Future<Equipamento> buscarPorId(int id) async => torno;

  @override
  Future<Equipamento> atualizar(int id, EquipamentoInput dados) async => torno;

  @override
  Future<void> excluir(int id) async {
    excluidos.add(id);
    itens = [];
  }
}

Future<void> abrirTela(
    WidgetTester tester, RepositorioFalso repositorio) async {
  tester.view.physicalSize = const Size(1200, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final sessao = SessaoService(AdministradorFake());
  await sessao.entrar('ana@exemplo.com', 'senha123');

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: sessao),
        ChangeNotifierProvider.value(
          value: EquipamentosService(repositorio, sessao),
        ),
      ],
      child: const MaterialApp(home: EquipamentosScreen()),
    ),
  );
}

void main() {
  testWidgets('mostra o carregando enquanto a API não responde',
      (tester) async {
    final repositorio = RepositorioFalso()..espera = Completer<void>();
    await abrirTela(tester, repositorio);
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repositorio.espera!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Torno CNC'), findsOneWidget);
  });

  testWidgets('mostra o erro e tenta de novo', (tester) async {
    final repositorio = RepositorioFalso()..falhaAoListar = 'API fora do ar';
    await abrirTela(tester, repositorio);
    await tester.pumpAndSettle();

    expect(find.text('API fora do ar'), findsOneWidget);

    repositorio.falhaAoListar = null;
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();

    expect(find.text('Torno CNC'), findsOneWidget);
  });

  testWidgets('a lista vazia diz o que foi buscado e o x limpa a busca',
      (tester) async {
    await abrirTela(tester, RepositorioFalso());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pumpAndSettle();

    expect(
      find.text('Nenhum equipamento com "xyz" no nome ou patrimônio.'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Limpar a busca'));
    await tester.pumpAndSettle();

    expect(find.text('Torno CNC'), findsOneWidget);
  });

  testWidgets('o formulário vazio mostra as frases', (tester) async {
    await abrirTela(tester, RepositorioFalso());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Novo equipamento'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(find.text('Informe o nome do equipamento.'), findsOneWidget);
    expect(find.text('Informe o patrimônio do equipamento.'), findsOneWidget);
  });

  testWidgets('a recusa da API aparece no formulário e na faixa',
      (tester) async {
    final repositorio = RepositorioFalso()
      ..recusaAoSalvar = 'Já existe um equipamento com este patrimônio';
    await abrirTela(tester, repositorio);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Novo equipamento'));
    await tester.pumpAndSettle();
    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), 'Serra');
    await tester.enterText(campos.at(1), 'Serra de bancada');
    await tester.enterText(campos.at(2), 'PAT-1');
    await tester.enterText(campos.at(3), '01012025');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();

    expect(
      find.text('Já existe um equipamento com este patrimônio'),
      findsOneWidget,
    );
    expect(find.text('Não deu para salvar.'), findsOneWidget);
  });

  testWidgets('excluir pede confirmação e a lista pede os dados de novo',
      (tester) async {
    final repositorio = RepositorioFalso();
    await abrirTela(tester, repositorio);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Excluir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(repositorio.excluidos, isEmpty);

    final pedidosAntes = repositorio.buscas.length;
    await tester.tap(find.byTooltip('Excluir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Excluir'));
    await tester.pumpAndSettle();

    expect(repositorio.excluidos, [1]);
    expect(repositorio.buscas.length, pedidosAntes + 1);
    expect(find.text('Equipamento excluído.'), findsOneWidget);
    expect(find.text('Nenhum equipamento encontrado.'), findsOneWidget);
  });
}
