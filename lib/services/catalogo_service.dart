import 'package:mortalha/models/magia.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/habilidade.dart';
import '../models/item.dart';
import 'ficha_service.dart';

/// Itens pessoais de cada jogador.
class ItemService {
  static final ItemService instance = ItemService._interno();
  ItemService._interno();

  SupabaseClient get _db => Supabase.instance.client;

  Future<List<Item>> listarMeus() async {
    final meuId = _db.auth.currentUser!.id;
    final dados = await _db
        .from('itens')
        .select()
        .eq('dono_id', meuId)
        .order('nome');
    return dados.map(Item.fromJson).toList();
  }

  Future<Item> criar(Item i) async {
    final linha = await _db.from('itens').insert(i.toJson()).select().single();
    return Item.fromJson(linha);
  }

  Future<void> atualizar(Item i) async {
    final linhas = await _db
        .from('itens')
        .update(i.toJson())
        .eq('id', i.id!)
        .select('id');
    if (linhas.isEmpty) {
      throw const FichaException('Não foi possível salvar (sem permissão?).');
    }
  }

  /// Atenção: apagar um item também o remove das fichas que o usam.
  Future<void> excluir(String id) async {
    await _db.from('itens').delete().eq('id', id);
  }
}

/// Habilidades: o banco só devolve as globais e as das suas mesas.
class HabilidadeService {
  static final HabilidadeService instance = HabilidadeService._interno();
  HabilidadeService._interno();

  SupabaseClient get _db => Supabase.instance.client;

  Future<List<Habilidade>> listar() async {
    final dados = await _db
        .from('habilidades')
        .select('*, mesas(nome)')
        .order('nome');
    return dados.map(Habilidade.fromJson).toList();
  }

  Future<void> criar(Habilidade h) async {
    await _db.from('habilidades').insert(h.toJson());
  }

  Future<void> atualizar(Habilidade h) async {
    final linhas = await _db
        .from('habilidades')
        .update(h.toJson())
        .eq('id', h.id!)
        .select('id');
    if (linhas.isEmpty) {
      throw const FichaException('Não foi possível salvar (sem permissão?).');
    }
  }

  Future<void> excluir(String id) async {
    await _db.from('habilidades').delete().eq('id', id);
  }
}

/// Magias pessoais de cada jogador (como os itens).
class MagiaService {
  static final MagiaService instance = MagiaService._interno();
  MagiaService._interno();

  SupabaseClient get _db => Supabase.instance.client;

  Future<List<Magia>> listarMinhas() async {
    final meuId = _db.auth.currentUser!.id;
    final dados = await _db
        .from('magias')
        .select()
        .eq('dono_id', meuId)
        .order('nome');
    return dados.map(Magia.fromJson).toList();
  }

  Future<Magia> criar(Magia m) async {
    final linha = await _db.from('magias').insert(m.toJson()).select().single();
    return Magia.fromJson(linha);
  }

  Future<void> atualizar(Magia m) async {
    final linhas = await _db
        .from('magias')
        .update(m.toJson())
        .eq('id', m.id!)
        .select('id');
    if (linhas.isEmpty) {
      throw const FichaException('Não foi possível salvar (sem permissão?).');
    }
  }

  /// Apagar a magia também a remove das fichas que a conhecem.
  Future<void> excluir(String id) async {
    await _db.from('magias').delete().eq('id', id);
  }
}
