
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/mesa.dart';
import '../models/tempo.dart';
import '../services/combate_service.dart';
import '../services/ficha_service.dart';
import 'avatar_ficha.dart';

/// Roda uma ação mostrando o erro numa SnackBar, se houver.
Future<void> _executar(
  BuildContext context,
  Future<void> Function() acao,
) async {
  try {
    await acao();
  } catch (e) {
    final msg = e is PostgrestException ? e.message : '$e';
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }
}

/// Aba "Combate" da mesa: rodada, ordem de iniciativa e turno atual (tempo real).
class CombateTab extends StatelessWidget {
  final Mesa mesa;
  final bool gerencia;
  const CombateTab({super.key, required this.mesa, required this.gerencia});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Combate?>(
      stream: CombateService.instance.combateAtivo(mesa.id),
      builder: (context, snap) {
        if (snap.hasError) return Center(child: Text('Erro: ${snap.error}'));
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final c = snap.data;
        if (c == null) return _SemCombate(mesa: mesa, gerencia: gerencia);
        return _CombateAtivo(combate: c, gerencia: gerencia);
      },
    );
  }
}

class _SemCombate extends StatelessWidget {
  final Mesa mesa;
  final bool gerencia;
  const _SemCombate({required this.mesa, required this.gerencia});

  Future<void> _iniciar(BuildContext context) async {
    final fichas = await FichaService.instance.listarDaMesa(mesa.id);
    if (!context.mounted) return;
    final marcados = {for (final f in fichas) f.id!};

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Quem entra no combate?'),
          content: SizedBox(
            width: 380,
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final f in fichas)
                  CheckboxListTile(
                    value: marcados.contains(f.id),
                    title: Text(f.nome),
                    subtitle: Text(
                      f.donoNome == null ? '' : 'de ${f.donoNome}',
                    ),
                    onChanged: (v) => setDialog(
                      () => v == true
                          ? marcados.add(f.id!)
                          : marcados.remove(f.id),
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Rolar iniciativa'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    await _executar(
      context,
      () => CombateService.instance.iniciar(mesa.id, marcados.toList()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Nenhum combate em andamento.\nFora de combate é uma cena.',
            textAlign: TextAlign.center,
          ),
          if (gerencia) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _iniciar(context),
              icon: const Icon(Icons.sports_martial_arts),
              label: const Text('Iniciar combate'),
            ),
          ],
        ],
      ),
    );
  }
}

class _CombateAtivo extends StatelessWidget {
  final Combate combate;
  final bool gerencia;
  const _CombateAtivo({required this.combate, required this.gerencia});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: StreamBuilder<List<Participante>>(
            stream: CombateService.instance.participantes(combate.id),
            builder: (context, snap) {
              if (snap.hasError) {
                return Center(child: Text('Erro: ${snap.error}'));
              }
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              return ListView(
                children: [
                  for (final p in snap.data!)
                    ListTile(
                      selected: p.ordem == combate.turnoAtual,
                      leading: AvatarFicha(
                        url: p.imagemUrl,
                        criatura: p.tipo == 'criatura',
                      ),
                      title: Text('${p.ordem + 1}. ${p.nome}'),
                      subtitle: Text(
                        'Iniciativa ${p.iniciativa} '
                        '(d20 ${p.dado} + ${p.bonus}) · PA ${p.paAtual}',
                      ),
                      trailing: p.ordem == combate.turnoAtual
                          ? const Icon(Icons.play_arrow)
                          : null,
                    ),
                ],
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: () => _executar(
                  context,
                  () => CombateService.instance.finalizarTurno(combate.id),
                ),
                icon: const Icon(Icons.skip_next),
                label: const Text('Finalizar turno'),
              ),
              if (gerencia) ...[
                OutlinedButton.icon(
                  onPressed: () => _executar(
                    context,
                    () =>
                        CombateService.instance.reiniciarIniciativa(combate.id),
                  ),
                  icon: const Icon(Icons.casino),
                  label: const Text('Reiniciar iniciativa'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _executar(
                    context,
                    () => CombateService.instance.encerrar(combate.id),
                  ),
                  icon: const Icon(Icons.stop),
                  label: const Text('Encerrar combate'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
