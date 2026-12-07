import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/ataque.dart';

/// Reações e dano dos ataques. As regras ficam no banco (RPC).
class AtaqueService {
  static final AtaqueService instance = AtaqueService._interno();
  AtaqueService._interno();

  SupabaseClient get _db => Supabase.instance.client;

  /// Ataques que aguardam MINHA reação (em tempo real, de qualquer mesa).
  Stream<List<Ataque>> pendentesParaMim() {
    final meuId = _db.auth.currentUser!.id;
    final limite = DateTime.now().toUtc().subtract(const Duration(hours: 2));
    return _db
        .from('ataques')
        .stream(primaryKey: ['id'])
        .eq('reage_por', meuId)
        .map((l) => l
            .where((j) =>
                j['status'] == 'aguardando' &&
                DateTime.parse(j['criado_em']).isAfter(limite))
            .map(Ataque.fromJson)
            .toList());
  }

  /// Acompanha um ataque (o atacante usa para saber o que o alvo escolheu).
  Stream<Ataque?> acompanhar(String id) => _db
      .from('ataques')
      .stream(primaryKey: ['id'])
      .eq('id', id)
      .map((l) => l.isEmpty ? null : Ataque.fromJson(l.first));

  Future<bool> esquivar(String id, int total, String desc) async {
    final r = await _db.rpc('reagir_esquivar',
        params: {'p_ataque': id, 'p_total': total, 'p_desc': desc}) as Map;
    return r['sucesso'] == true;
  }

  Future<int> bloquear(String id) async {
    final r = await _db.rpc('reagir_bloquear', params: {'p_ataque': id}) as Map;
    return (r['bloqueio'] as num).toInt();
  }

  Future<void> semReacao(String id) async {
    await _db.rpc('reagir_nenhuma', params: {'p_ataque': id});
  }

  /// true = o contra-ataque venceu o acerto.
  Future<bool> contraAtacar({
    required String id,
    String? itemId,
    String? magiaId,
    required int total,
    required List<int> dados,
    required String desc,
  }) async {
    final r = await _db.rpc('reagir_contra', params: {
      'p_ataque': id,
      'p_item': itemId,
      'p_magia': magiaId,
      'p_total': total,
      'p_dados': dados,
      'p_desc': desc,
    }) as Map;
    return r['venceu'] == true;
  }

  Future<int> dano(String id, int total, String desc) async {
    final r = await _db.rpc('ataque_dano',
        params: {'p_ataque': id, 'p_total': total, 'p_desc': desc}) as Map;
    return (r['aplicado'] as num).toInt();
  }

  Future<void> cancelar(String id) async {
    await _db.rpc('cancelar_ataque', params: {'p_ataque': id});
  }
}