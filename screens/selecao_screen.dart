import 'package:flutter/material.dart';

/// Tela "escolha um da lista" (com busca). Devolve o escolhido via Navigator.pop.
/// Com [criar], mostra o botão de novo (o criado já é devolvido como escolhido).
/// Com [editar] / [excluir], mostra os ícones em cada linha (devolvem true se mudou).
class SelecaoScreen<T> extends StatefulWidget {
  final String titulo, vazio, rotuloNovo;
  final Future<List<T>> Function() carregar;
  final String Function(T) tituloDe, subtituloDe;
  final Future<T?> Function()? criar;
  final Future<bool> Function(T)? editar, excluir;
  final Widget Function(T)? leadingDe;

  const SelecaoScreen({
    super.key,
    required this.titulo,
    required this.carregar,
    required this.tituloDe,
    required this.subtituloDe,
    this.vazio = 'Nada disponível.',
    this.rotuloNovo = 'Novo',
    this.criar,
    this.editar,
    this.excluir,
    this.leadingDe,
  });

  @override
  State<SelecaoScreen<T>> createState() => _SelecaoScreenState<T>();
}

class _SelecaoScreenState<T> extends State<SelecaoScreen<T>> {
  late Future<List<T>> _futuro = widget.carregar();
  String _busca = '';

  void _recarregar() {
    setState(() {
      _futuro = widget.carregar();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.titulo)),

      floatingActionButton: widget.criar == null
          ? null
          : FloatingActionButton(
              onPressed: () async {
                final novo = await widget.criar!();
                if (novo != null && mounted) Navigator.pop(context, novo);
              },
              tooltip: widget.rotuloNovo,
              child: const Icon(Icons.add),
            ),

      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Pesquisar',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _busca = v.toLowerCase()),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<T>>(
              future: _futuro,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(child: Text('Erro: ${snap.error}'));
                }
                final lista = snap.data!
                    .where(
                      (x) => widget.tituloDe(x).toLowerCase().contains(_busca),
                    )
                    .toList();
                if (lista.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(widget.vazio, textAlign: TextAlign.center),
                    ),
                  );
                }
                return ListView.builder(
                  itemCount: lista.length,
                  itemBuilder: (context, i) {
                    final x = lista[i];
                    return ListTile(
                      leading: widget.leadingDe?.call(x),
                      title: Text(widget.tituloDe(x)),
                      subtitle: Text(widget.subtituloDe(x)),
                      onTap: () => Navigator.pop(context, x),
                      trailing:
                          (widget.editar == null && widget.excluir == null)
                          ? const Icon(Icons.chevron_right)
                          : Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (widget.editar != null)
                                  IconButton(
                                    icon: const Icon(Icons.edit),
                                    tooltip: 'Editar',
                                    onPressed: () async {
                                      final mudou = await widget.editar!(x);
                                      if (mudou && mounted) _recarregar();
                                    },
                                  ),
                                if (widget.excluir != null)
                                  IconButton(
                                    icon: const Icon(Icons.delete),
                                    tooltip: 'Excluir',
                                    onPressed: () async {
                                      final mudou = await widget.excluir!(x);
                                      if (mudou && mounted) _recarregar();
                                    },
                                  ),
                              ],
                            ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
