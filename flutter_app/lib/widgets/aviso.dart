import 'package:flutter/material.dart';

/// Faixa no rodapé: verde quando deu certo, vermelha quando não deu.
void avisar(BuildContext context, String mensagem, {bool erro = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(mensagem),
        backgroundColor: erro ? Colors.red.shade700 : Colors.green.shade700,
      ),
    );
}
