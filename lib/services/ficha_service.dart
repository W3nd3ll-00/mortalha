import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/ficha.dart';

/// Erro de regra de negócio, com mensagem pronta para o usuário.
class FichaException implements Exception {
  final String mensagem;
  const FichaException(this.mensagem);
  @override
  String toString() => mensagem;
}

/// Toda a comunicação com o banco sobre fichas.
/// Quem vê o quê é decidido pelo RLS do banco, não aqui.
class FichaService {
  static final FichaService instance = FichaService._interno();
  FichaService._interno();

  SupabaseClient get _db => Supabase.instance.client;

    static const _consulta = '*, profiles(nome), mesas(nome), '
      'ficha_itens(quantidade, equipado, itens(*)), '
      'ficha_magias(magias(*)), '
      'ficha_habilidades(habilidades(*)), '
      'efeitos(*)';

  /// Meus personagens.
  Future<List<Ficha>> listarMeusPersonagens() async {
    final meuId = _db.auth.currentUser!.id;
    final dados = await _db
        .from('fichas')
        .select(_consulta)
        .eq('usuario_id', meuId)
        .eq('tipo', 'personagem')
        .order('nome');
    return dados.map(Ficha.fromJson).toList();
  }

  /// Fichas de uma mesa. Mestre vê todas; jogador só as próprias (RLS).
  Future<List<Ficha>> listarDaMesa(String mesaId) async {
    final dados = await _db
        .from('fichas')
        .select(_consulta)
        .eq('mesa_id', mesaId)
        .order('tipo')
        .order('nome');
    return dados.map(Ficha.fromJson).toList();
  }

  /// Todas as fichas do sistema (só o moderador recebe tudo).
  Future<List<Ficha>> listarTodas() async {
    final dados = await _db.from('fichas').select(_consulta).order('nome');
    return dados.map(Ficha.fromJson).toList();
  }

  Future<Ficha> buscar(String id) async {
    final linha =
        await _db.from('fichas').select(_consulta).eq('id', id).single();
    return Ficha.fromJson(linha);
  }

  Future<Ficha> criar(Ficha f) async {
    final linha =
        await _db.from('fichas').insert(f.toJson()).select(_consulta).single();
    return Ficha.fromJson(linha);
  }

  Future<void> atualizar(Ficha f) async {
    final linhas = await _db
        .from('fichas')
        .update(f.toJson())
        .eq('id', f.id!)
        .select('id');
    if (linhas.isEmpty) {
      throw const FichaException('Não foi possível salvar (sem permissão?).');
    }
  }

  Future<void> excluir(String id) async {
    await _db.from('fichas').delete().eq('id', id);
  }

  /// Troca criatura entre racional/irracional (recusa se houver itens).
  Future<void> alterarRacionalidade(String fichaId, bool racional) async {
    if (!racional) {
      final itens = await _db
          .from('ficha_itens')
          .select('item_id')
          .eq('ficha_id', fichaId);
      if (itens.isNotEmpty) {
        throw const FichaException(
            'Esvazie o inventário antes de tornar a criatura irracional.');
      }
    }
    final linhas = await _db
        .from('fichas')
        .update({'racional': racional})
        .eq('id', fichaId)
        .eq('tipo', 'criatura')
        .select('id');
    if (linhas.isEmpty) {
      throw const FichaException('Não foi possível alterar (sem permissão?).');
    }
  }

  // ---------- Inventário ----------
  Future<void> definirItem({
    required String fichaId,
    required String itemId,
    required int quantidade,
  }) async {
    await _db.from('ficha_itens').upsert(
      {'ficha_id': fichaId, 'item_id': itemId, 'quantidade': quantidade},
      onConflict: 'ficha_id,item_id',
    );
  }

  Future<void> removerItem(String fichaId, String itemId) async {
    await _db
        .from('ficha_itens')
        .delete()
        .eq('ficha_id', fichaId)
        .eq('item_id', itemId);
  }

    // ---------- Equipar armaduras ----------
    Future<void> definirEquipado(
      String fichaId, String itemId, bool equipado) async {
    final linhas = await _db
        .from('ficha_itens')
        .update({'equipado': equipado})
        .eq('ficha_id', fichaId)
        .eq('item_id', itemId)
        .select('item_id');
    if (linhas.isEmpty) {
      throw const FichaException('Não foi possível equipar (sem permissão?).');
    }
  }

  // ---------- Magias ----------
  Future<void> adicionarMagia(String fichaId, String magiaId) async {
    await _db.from('ficha_magias').upsert(
      {'ficha_id': fichaId, 'magia_id': magiaId},
      onConflict: 'ficha_id,magia_id',
    );
  }

  Future<void> removerMagia(String fichaId, String magiaId) async {
    await _db
        .from('ficha_magias')
        .delete()
        .eq('ficha_id', fichaId)
        .eq('magia_id', magiaId);
  }

  // ---------- Efeitos e cena ----------
  Future<void> removerEfeito(String efeitoId) async {
    await _db.from('efeitos').delete().eq('id', efeitoId);
  }

  /// Fim da cena: remove os efeitos que duram "até o fim da cena".
  Future<void> finalizarCena(String fichaId) async {
    await _db
        .from('efeitos')
        .delete()
        .eq('ficha_id', fichaId)
        .eq('duracao_tipo', 'cena');
  }

  // ---------- Habilidades ----------
  Future<void> adicionarHabilidade(String fichaId, String habilidadeId) async {
    await _db.from('ficha_habilidades').upsert(
      {'ficha_id': fichaId, 'habilidade_id': habilidadeId},
      onConflict: 'ficha_id,habilidade_id',
    );
  }

  Future<void> removerHabilidade(String fichaId, String habilidadeId) async {
    await _db
        .from('ficha_habilidades')
        .delete()
        .eq('ficha_id', fichaId)
        .eq('habilidade_id', habilidadeId);
  }

// IMAGEM
  /// Grava só a imagem (não mexe nos outros campos da ficha).
  Future<void> definirImagem(String fichaId, String url) async {
    final linhas = await _db
        .from('fichas')
        .update({'imagem_url': url})
        .eq('id', fichaId)
        .select('id');
    if (linhas.isEmpty) {
      throw const FichaException('Não foi possível salvar a imagem (sem permissão?).');
    }
  }
}