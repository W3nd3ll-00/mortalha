import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/mesa.dart';
import 'app_state.dart';
import 'ficha_service.dart';

/// Mesas, combate e registro (log) da mesa.
class MesaService {
  static final MesaService instance = MesaService._interno();
  MesaService._interno();

  SupabaseClient get _db => Supabase.instance.client;
  String get _meuId => _db.auth.currentUser!.id;

  static const _consulta = '*, mesa_membros(usuario_id, papel, profiles(nome))';

  /// Mesas de que participo (moderador recebe todas).
  Future<List<Mesa>> listar() async {
    final dados = await _db.from('mesas').select(_consulta).order('nome');
    return dados.map((j) => Mesa.fromJson(j, _meuId)).toList();
  }

  Future<Mesa> buscar(String id) async {
    final linha = await _db.from('mesas').select(_consulta).eq('id', id).single();
    return Mesa.fromJson(linha, _meuId);
  }

  /// Cria a mesa; o trigger do banco me coloca como mestre.
  Future<void> criar(String nome) async {
    await _db.from('mesas').insert({'nome': nome.trim()});
  }

  /// Entra numa mesa pelo código de convite.
  Future<void> entrarPorCodigo(String codigo) async {
    await _db.rpc('entrar_na_mesa', params: {'p_codigo': codigo});
  }

  Future<void> excluir(String mesaId) async {
    final linhas = await _db.from('mesas').delete().eq('id', mesaId).select('id');
    if (linhas.isEmpty) {
      throw const FichaException('Não foi possível excluir (sem permissão?).');
    }
  }

  /// Expulsar alguém (mestre) ou sair da mesa (passe o próprio id).
  Future<void> removerMembro(String mesaId, String usuarioId) async {
    await _db
        .from('mesa_membros')
        .delete()
        .eq('mesa_id', mesaId)
        .eq('usuario_id', usuarioId);
  }

  Future<void> sair(String mesaId) => removerMembro(mesaId, _meuId);

    // ---------- Combate ----------

  Future<List<Alvo>> listarAlvos(String mesaId) async {
    final dados =
        await _db.rpc('listar_alvos', params: {'p_mesa': mesaId}) as List;
    return dados.map((e) => Alvo.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// ETAPA 1: acerto. Devolve true se passou da CA (o valor da CA não é revelado).
   Future<({bool acertou, String? ataqueId})> ataqueAcerto({
    required String origemId,
    required String alvoId,
    String? itemId,
    String? magiaId,
    required int total,
    required List<int> dados,
    required String detalhe,
  }) async {
    final r = await _db.rpc('ataque_acerto', params: {
      'p_origem': origemId,
      'p_alvo': alvoId,
      'p_item': itemId,
      'p_magia': magiaId,
      'p_total': total,
      'p_dados': dados,
      'p_desc': detalhe,
    }) as Map;
    return (acertou: r['acertou'] == true, ataqueId: r['ataque_id'] as String?);
  }

  /// ETAPA 2: dano (só funciona depois de um acerto). Devolve o dano aplicado.
  Future<int> ataqueDano({
    required String origemId,
    required String alvoId,
    required int total,
    required String detalhe,
    required String fonte,
  }) async {
    final r = await _db.rpc('ataque_dano', params: {
      'p_origem': origemId,
      'p_alvo': alvoId,
      'p_total': total,
      'p_desc': detalhe,
      'p_fonte': fonte,
    });
    return ((r as Map)['aplicado'] as num).toInt();
  }

  /// Cura: aceita automaticamente. Devolve o PV recuperado.
  Future<int> aplicarCura({
    required String origemId,
    required String alvoId,
    String? itemId,
    String? magiaId,
    required int total,
    required String detalhe,
  }) async {
    final r = await _db.rpc('aplicar_cura', params: {
      'p_origem': origemId,
      'p_alvo': alvoId,
      'p_item': itemId,
      'p_magia': magiaId,
      'p_total': total,
      'p_desc': detalhe,
    });
    return ((r as Map)['aplicado'] as num).toInt();
  }

  // ---------- Registro da mesa ----------

  Future<void> registrarRolagem(String mesaId, String texto) async {
    await _db.from('mesa_log').insert({
      'mesa_id': mesaId,
      'autor_nome': AppState.instance.usuarioLogado!.nome,
      'acao': 'rolagem',
      'texto': texto,
    });
  }

  /// Fluxo em tempo real: a lista se atualiza sozinha quando alguém rola/ataca.
  Stream<List<Map<String, dynamic>>> registroDaMesa(String mesaId) => _db
      .from('mesa_log')
      .stream(primaryKey: ['id'])
      .eq('mesa_id', mesaId)
      .order('criado_em', ascending: false)
      .limit(100);
}