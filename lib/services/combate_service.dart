import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/tempo.dart';

/// Combate, rodadas e turnos. As regras ficam no banco (funções RPC).
class CombateService {
  static final CombateService instance = CombateService._interno();
  CombateService._interno();

  SupabaseClient get _db => Supabase.instance.client;

  /// Combate ativo da mesa (null se não houver). Atualiza em tempo real.
  Stream<Combate?> combateAtivo(String mesaId) => _db
      .from('combates')
      .stream(primaryKey: ['id'])
      .eq('mesa_id', mesaId)
      .map((linhas) {
        final ativos = linhas.where((l) => l['ativo'] == true).toList();
        if (ativos.isEmpty) return null;
        ativos.sort(
          (a, b) => (b['iniciado_em'] as String).compareTo(
            a['iniciado_em'] as String,
          ),
        );
        return Combate.fromJson(ativos.first);
      });

  Stream<List<Participante>> participantes(String combateId) => _db
      .from('combate_participantes')
      .stream(primaryKey: ['combate_id', 'ficha_id'])
      .eq('combate_id', combateId)
      .order('ordem')
      .map((l) => l.map(Participante.fromJson).toList());

  Future<void> iniciar(String mesaId, List<String> fichaIds) async {
    await _db.rpc(
      'iniciar_combate',
      params: {'p_mesa': mesaId, 'p_fichas': fichaIds},
    );
  }

  Future<void> finalizarTurno(String combateId) async {
    await _db.rpc('finalizar_turno', params: {'p_combate': combateId});
  }

  Future<void> reiniciarIniciativa(String combateId) async {
    await _db.rpc('reiniciar_iniciativa', params: {'p_combate': combateId});
  }

  Future<void> encerrar(String combateId) async {
    await _db.rpc('encerrar_combate', params: {'p_combate': combateId});
  }

  /// Todos os combates ativos que posso ver (para os avisos em qualquer tela).
  Stream<List<Combate>> ativos() => _db
      .from('combates')
      .stream(primaryKey: ['id'])
      .map(
        (l) =>
            l.where((j) => j['ativo'] == true).map(Combate.fromJson).toList(),
      );
}
