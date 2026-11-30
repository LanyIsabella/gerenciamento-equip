import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:equip_control_app/routes.dart';
import 'package:equip_control_app/screens/home_screen.dart';
import 'package:equip_control_app/screens/register_screen.dart';
import 'package:equip_control_app/services/sessao_service.dart';

import 'fake_auth_repository.dart';

Future<void> preencherCadastro(WidgetTester tester) async {
  final campos = find.byType(TextFormField);
  await tester.enterText(campos.at(0), 'Ana');
  await tester.enterText(campos.at(1), 'ana@ifg.edu.br');
  await tester.enterText(campos.at(2), 'senha123');
}

void main() {
  testWidgets('formulário vazio mostra as frases e não cadastra',
      (tester) async {
    final sessao = SessaoService(FakeAuthRepository());

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: sessao,
        child: const MaterialApp(home: RegisterScreen()),
      ),
    );

    await tester.tap(find.text('Cadastrar'));
    await tester.pumpAndSettle();

    expect(find.text('Informe o seu nome.'), findsOneWidget);
    expect(find.text('Informe um e-mail válido.'), findsOneWidget);
    expect(find.text('A senha precisa de pelo menos 6 caracteres.'),
        findsOneWidget);
    expect(sessao.autenticada, isFalse);
  });

  testWidgets('mostra erro de cadastro sem expor status ou JSON',
      (tester) async {
    final repository = FakeAuthRepository()
      ..erroNoCadastro = 'E-mail já cadastrado';

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => SessaoService(repository),
        child: const MaterialApp(
          home: RegisterScreen(),
        ),
      ),
    );

    await preencherCadastro(tester);
    await tester.tap(find.text('Cadastrar'));
    await tester.pumpAndSettle();

    expect(find.text('E-mail já cadastrado'), findsOneWidget);
    expect(find.textContaining('409'), findsNothing);
    expect(find.textContaining('detail'), findsNothing);
  });

  testWidgets('cadastro bem-sucedido abre a tela inicial', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => SessaoService(FakeAuthRepository()),
        child: MaterialApp(
          initialRoute: AppRoutes.register,
          routes: {
            AppRoutes.register: (_) => const RegisterScreen(),
            AppRoutes.home: (_) => const HomeScreen(),
          },
        ),
      ),
    );

    await preencherCadastro(tester);
    await tester.tap(find.text('Cadastrar'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
