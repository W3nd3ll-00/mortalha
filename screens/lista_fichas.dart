import 'package:flutter/material.dart';

import '../models/ficha.dart';
import 'ficha_screen.dart';
import 'avatar_ficha.dart';

/// Lista reutilizável de fichas: recebe QUAL consulta rodar
/// e se mostra o botão (+) (e para qual tipo de ficha).
class ListaFichas extends StatefulWidget {
  final Future<List<Ficha>> Function() carregar;
  final TipoFicha? tipoNovo; // null = sem botão (+)
  final String? mesaId; // mesa para onde vão as fichas novas (criaturas)
  final bool mostrarDono;
  final bool mostrarMesa;

  const ListaFichas({
    super.key,
    required this.carregar,
    this.tipoNovo,
    this.mesaId,
    this.mostrarDono = false,
    this.mostrarMesa = false,
  });

  @override
  State<ListaFichas> createState() => _ListaFichasState();
}

class _ListaFichasState extends State<ListaFichas> {
  late Future<List<Ficha>> _futuro = widget.carregar();

void _recarregar() {
    setState(() {
      _futuro = widget.carregar();
    });
  }
  Future<void> _abrir({Ficha? ficha}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FichaScreen(
          ficha: ficha,
          tipoNovo: widget.tipoNovo,
          mesaId: widget.mesaId,
        ),
      ),
    );
    if (mounted) _recarregar(); // ao voltar, recarrega do banco
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: widget.tipoNovo == null
          ? null
          : FloatingActionButton(
              onPressed: () => _abrir(),
              tooltip: 'Nova ficha',
              child: const Icon(Icons.add),
            ),
      body: FutureBuilder<List<Ficha>>(
        future: _futuro,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Erro ao carregar:\n${snap.error}',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _recarregar,
                    child: const Text('Tentar de novo'),
                  ),
                ],
              ),
            );
          }
          final fichas = snap.data!;
          if (fichas.isEmpty) {
            return const Center(child: Text('Nenhuma ficha por aqui ainda.'));
          }
          return ListView.builder(
            itemCount: fichas.length,
            itemBuilder: (context, i) {
              final f = fichas[i];
              final detalhes = [
                if (f.classe.isNotEmpty) f.classe,
                if (f.tipo == TipoFicha.criatura)
                  f.racional ? 'Racional' : 'Irracional',
                if (widget.mostrarMesa && f.mesaNome != null)
                  'Mesa: ${f.mesaNome}',
                if (widget.mostrarDono && f.donoNome != null)
                  'de ${f.donoNome}',
              ].join(' · ');
              return ListTile(
                leading: AvatarFicha(
                  url: f.imagemUrl,
                  criatura: f.tipo == TipoFicha.criatura,
                ),
                title: Text(f.nome),
                subtitle: detalhes.isEmpty ? null : Text(detalhes),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _abrir(ficha: f),
              );
            },
          );
        },
      ),
    );
  }
}
