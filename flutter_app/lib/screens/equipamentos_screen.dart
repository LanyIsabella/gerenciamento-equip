import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/date_format.dart';
import '../models/equipamento.dart';
import '../services/equipamentos_service.dart';
import '../services/sessao_service.dart';
import '../routes.dart';
import '../widgets/app_shell.dart';
import '../widgets/aviso.dart';
import '../widgets/estados_da_lista.dart';
import '../widgets/equipamento_form_dialog.dart';
import '../widgets/status_badge.dart';

const _categorias = <int, String>{
  1: 'Máquinas Pesadas',
  2: 'Ferramentas Elétricas',
  3: 'Equipamentos de TI',
  4: 'Veículos Industriais',
  5: 'Instrumentos de Medição',
};
const _status = ['Todos os status', 'Ativo', 'Em Manutenção', 'Inativo'];

class EquipamentosScreen extends StatefulWidget {
  const EquipamentosScreen({super.key});

  @override
  State<EquipamentosScreen> createState() => _EquipamentosScreenState();
}

class _EquipamentosScreenState extends State<EquipamentosScreen> {
  final busca = TextEditingController();
  String categoria = 'Todas as categorias';
  String status = _status.first;
  String termoBuscado = '';
  late Future<String?> carregamento;

  EquipamentosService? get service => context.read<EquipamentosService?>();

  @override
  void initState() {
    super.initState();
    carregamento = Future.microtask(_buscar);
  }

  @override
  void dispose() {
    busca.dispose();
    super.dispose();
  }

  /// Busca na API e devolve o erro da listagem, se houver.
  Future<String?> _buscar() async {
    final atual = mounted ? service : null;
    if (atual == null) return null;
    final idCategoria = _categorias.entries
        .where((item) => item.value == categoria)
        .map((item) => item.key)
        .firstOrNull;
    termoBuscado = busca.text.trim();
    await atual.carregar(
      busca: termoBuscado,
      idCategoria: idCategoria,
      status: status == _status.first ? null : status,
    );
    return atual.erro;
  }

  void _recarregar() {
    final novo = _buscar();
    setState(() {
      carregamento = novo;
    });
  }

  String _mensagemListaVazia() {
    if (termoBuscado.isNotEmpty) {
      return 'Nenhum equipamento com "$termoBuscado" no nome ou patrimônio.';
    }
    if (categoria != 'Todas as categorias' || status != _status.first) {
      return 'Nenhum equipamento com os filtros escolhidos.';
    }
    return 'Nenhum equipamento encontrado.';
  }

  bool get podeGerenciar {
    return context
            .read<SessaoService>()
            .usuario
            ?.cargo
            .podeGerenciarEquipamentos ??
        false;
  }

  @override
  Widget build(BuildContext context) {
    final estado = context.watch<EquipamentosService?>();
    final itens = estado?.itens ?? const <Equipamento>[];

    return AppShell(
      title: 'Equipamentos',
      description: '${itens.length} equipamentos cadastrados.',
      action: podeGerenciar
          ? ElevatedButton.icon(
              onPressed: () => _abrirFormulario(),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Novo equipamento'),
            )
          : null,
      child: Column(
        children: [
          _Filtros(
            busca: busca,
            categoria: categoria,
            status: status,
            onBusca: (_) => _recarregar(),
            onLimpar: () {
              busca.clear();
              _recarregar();
            },
            onCategoria: (value) {
              setState(() => categoria = value);
              _recarregar();
            },
            onStatus: (value) {
              setState(() => status = value);
              _recarregar();
            },
          ),
          const SizedBox(height: 16),
          FutureBuilder<String?>(
            future: carregamento,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              final falha = snapshot.data;
              if (falha != null) {
                return ErroDaLista(
                  mensagem: falha,
                  aoTentarDeNovo: _recarregar,
                );
              }
              if (itens.isEmpty) return ListaVazia(_mensagemListaVazia());
              return LayoutBuilder(
                builder: (context, constraints) => constraints.maxWidth < 760
                    ? _Cards(itens, podeGerenciar, _abrirDetalhe,
                        _abrirFormulario, _excluir)
                    : _Tabela(itens, podeGerenciar, _abrirDetalhe,
                        _abrirFormulario, _excluir),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _abrirFormulario([Equipamento? existente]) async {
    if (service == null) return;
    final dados = await showEquipamentoForm(
      context,
      inicial: existente,
      onSubmit: (dados) async {
        final sucesso = existente == null
            ? await service!.criar(dados)
            : await service!.atualizar(existente.id, dados);
        if (!sucesso && mounted) {
          avisar(context, 'Não deu para salvar.', erro: true);
        }
        return sucesso
            ? null
            : service!.erro ?? 'Não foi possível salvar o equipamento.';
      },
    );
    if (dados != null && mounted) {
      avisar(context, 'Equipamento salvo com sucesso.');
      _recarregar();
    }
  }

  Future<void> _excluir(Equipamento equipamento) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Excluir equipamento?'),
        content: Text('“${equipamento.nome}” será removido permanentemente.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted || service == null) return;
    final sucesso = await service!.excluir(equipamento.id);
    if (!mounted) return;
    avisar(
      context,
      sucesso
          ? 'Equipamento excluído.'
          : service!.erro ?? 'Não foi possível excluir.',
      erro: !sucesso,
    );
    if (sucesso) _recarregar();
  }

  void _abrirDetalhe(Equipamento equipamento) {
    Navigator.pushNamed(context, AppRoutes.equipamentoDetalhe,
        arguments: equipamento.id);
  }
}

class _Filtros extends StatelessWidget {
  final TextEditingController busca;
  final String categoria;
  final String status;
  final ValueChanged<String> onBusca;
  final VoidCallback onLimpar;
  final ValueChanged<String> onCategoria;
  final ValueChanged<String> onStatus;

  const _Filtros({
    required this.busca,
    required this.categoria,
    required this.status,
    required this.onBusca,
    required this.onLimpar,
    required this.onCategoria,
    required this.onStatus,
  });

  @override
  Widget build(BuildContext context) {
    final categorias = ['Todas as categorias', ..._categorias.values];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 300,
              child: TextField(
                controller: busca,
                onChanged: onBusca,
                decoration: InputDecoration(
                  labelText: 'Buscar por nome ou patrimônio',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    tooltip: 'Limpar a busca',
                    icon: const Icon(Icons.close),
                    onPressed: onLimpar,
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 230,
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: categoria,
                decoration: const InputDecoration(labelText: 'Categoria'),
                items: categorias
                    .map((item) =>
                        DropdownMenuItem(value: item, child: Text(item)))
                    .toList(),
                onChanged: (value) => onCategoria(value!),
              ),
            ),
            SizedBox(
              width: 190,
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: status,
                decoration: const InputDecoration(labelText: 'Status'),
                items: _status
                    .map((item) =>
                        DropdownMenuItem(value: item, child: Text(item)))
                    .toList(),
                onChanged: (value) => onStatus(value!),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tabela extends StatefulWidget {
  final List<Equipamento> itens;
  final bool podeGerenciar;
  final ValueChanged<Equipamento> detalhes;
  final ValueChanged<Equipamento> editar;
  final ValueChanged<Equipamento> excluir;

  const _Tabela(
    this.itens,
    this.podeGerenciar,
    this.detalhes,
    this.editar,
    this.excluir,
  );

  @override
  State<_Tabela> createState() => _TabelaState();
}

class _TabelaState extends State<_Tabela> {
  int? expandida;

  Map<int, TableColumnWidth> get _colunas => const {
        0: FlexColumnWidth(0.5),
        1: FlexColumnWidth(2.4),
        2: FlexColumnWidth(1.5),
        3: FlexColumnWidth(1.2),
        4: FlexColumnWidth(1.8),
        5: FlexColumnWidth(2.1),
      };

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Table(
              columnWidths: _colunas,
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                TableRow(
                  children: [
                    'ID',
                    'Nome',
                    'Patrimônio',
                    'Status',
                    'Responsável',
                    'Ações',
                  ].map(_cabecalho).toList(),
                ),
              ],
            ),
          ),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.itens.length,
            itemBuilder: (context, indice) {
              final item = widget.itens[indice];
              return _LinhaTabelaEquipamento(
                item: item,
                podeGerenciar: widget.podeGerenciar,
                expandida: expandida == item.id,
                colunas: _colunas,
                onDetalhes: () => widget.detalhes(item),
                onEditar: () => widget.editar(item),
                onExcluir: () => widget.excluir(item),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _cabecalho(String texto) {
    return Text(texto, style: const TextStyle(fontWeight: FontWeight.w700));
  }
}

class _LinhaTabelaEquipamento extends StatelessWidget {
  final Equipamento item;
  final bool podeGerenciar;
  final bool expandida;
  final Map<int, TableColumnWidth> colunas;
  final VoidCallback onDetalhes;
  final VoidCallback onEditar;
  final VoidCallback onExcluir;

  const _LinhaTabelaEquipamento({
    required this.item,
    required this.podeGerenciar,
    required this.expandida,
    required this.colunas,
    required this.onDetalhes,
    required this.onEditar,
    required this.onExcluir,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Table(
            columnWidths: colunas,
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              TableRow(
                children: [
                  Text(item.id.toString()),
                  Text(item.nome, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(item.patrimonio,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: StatusBadge(item.status),
                  ),
                  Text(item.responsavel.nome,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  _acoes(context),
                ],
              ),
            ],
          ),
        ),
        if (expandida)
          Container(
            width: double.infinity,
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Wrap(
              spacing: 28,
              runSpacing: 8,
              children: [
                _DetalheEquipamento(
                  label: 'Aquisição',
                  value: formatarDataBr(item.dataAquisicao),
                ),
                _DetalheEquipamento(
                  label: 'Categoria',
                  value: item.categoria.nome,
                ),
                _DetalheEquipamento(
                  label: 'Patrimônio',
                  value: item.patrimonio,
                ),
                _DetalheEquipamento(
                  label: 'Responsável',
                  value: item.responsavel.nome,
                ),
              ],
            ),
          ),
        const Divider(height: 1),
      ],
    );
  }

  Widget _acoes(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        TextButton.icon(
          onPressed: onDetalhes,
          icon: Icon(
            expandida ? Icons.keyboard_arrow_up : Icons.visibility_outlined,
            size: 18,
          ),
          label: Text(expandida ? 'Ocultar' : 'Detalhes'),
        ),
        if (podeGerenciar)
          IconButton(
            tooltip: 'Editar',
            onPressed: onEditar,
            icon: const Icon(Icons.edit_outlined, size: 20),
          ),
        if (podeGerenciar)
          IconButton(
            tooltip: 'Excluir',
            onPressed: onExcluir,
            icon: const Icon(Icons.delete_outline, size: 20),
          ),
      ],
    );
  }
}

class _DetalheEquipamento extends StatelessWidget {
  final String label;
  final String value;

  const _DetalheEquipamento({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: RichText(
        text: TextSpan(
          style: DefaultTextStyle.of(context).style,
          children: [
            TextSpan(
              text: '$label: ',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: value),
          ],
        ),
      ),
    );
  }
}

class _Cards extends StatelessWidget {
  final List<Equipamento> itens;
  final bool podeGerenciar;
  final ValueChanged<Equipamento> detalhes;
  final ValueChanged<Equipamento> editar;
  final ValueChanged<Equipamento> excluir;

  const _Cards(
      this.itens, this.podeGerenciar, this.detalhes, this.editar, this.excluir);

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: itens.length,
      itemBuilder: (context, indice) {
        final item = itens[indice];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: Icon(Icons.inventory_2_outlined),
                    ),
                    Expanded(
                      child: Text(
                        item.nome,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusBadge(item.status),
                  ],
                ),
                const SizedBox(height: 8),
                Text('${item.patrimonio} · ${item.categoria.nome}'),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => detalhes(item),
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    label: const Text('Ver detalhes'),
                  ),
                ),
                if (podeGerenciar) ...[
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerRight,
                    child: _Acoes(
                      item,
                      podeGerenciar,
                      detalhes,
                      editar,
                      excluir,
                      mostrarDetalhes: false,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Acoes extends StatelessWidget {
  final Equipamento item;
  final bool podeGerenciar;
  final ValueChanged<Equipamento> detalhes;
  final ValueChanged<Equipamento> editar;
  final ValueChanged<Equipamento> excluir;
  final bool mostrarDetalhes;

  const _Acoes(
      this.item, this.podeGerenciar, this.detalhes, this.editar, this.excluir,
      {this.mostrarDetalhes = true});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 0,
      children: [
        if (mostrarDetalhes)
          IconButton(
            tooltip: 'Ver detalhes',
            onPressed: () => detalhes(item),
            icon: const Icon(Icons.visibility_outlined, size: 20),
          ),
        if (podeGerenciar) ...[
          IconButton(
            tooltip: 'Editar',
            onPressed: () => editar(item),
            icon: const Icon(Icons.edit_outlined, size: 20),
          ),
          IconButton(
            tooltip: 'Excluir',
            onPressed: () => excluir(item),
            icon: const Icon(Icons.delete_outline, size: 20),
          ),
        ],
      ],
    );
  }
}
