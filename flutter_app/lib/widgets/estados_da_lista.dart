import 'package:flutter/material.dart';

class ErroDaLista extends StatelessWidget {
  final String mensagem;
  final VoidCallback aoTentarDeNovo;

  const ErroDaLista({
    super.key,
    required this.mensagem,
    required this.aoTentarDeNovo,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            mensagem,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: aoTentarDeNovo,
            child: const Text('Tentar de novo'),
          ),
        ],
      ),
    );
  }
}

class ListaVazia extends StatelessWidget {
  final String mensagem;

  const ListaVazia(this.mensagem, {super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Center(child: Text(mensagem)),
      ),
    );
  }
}
