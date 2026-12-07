import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:mortalha/models/usuario.dart';

class AppState extends ChangeNotifier {
  static final AppState instance = AppState._interno();
  AppState._interno();

  SupabaseClient get _db => Supabase.instance.client;

  Usuario? usuarioLogado;

  Future<void> iniciar() async {
    await _carregarPerfil();

    _db.auth.onAuthStateChange.listen((_) => _carregarPerfil());
  }

  Future<void> _carregarPerfil() async {
    final user = _db.auth.currentUser;

    if (user == null) {
      usuarioLogado = null;
    } else {
      try {
        final linha = await _db
            .from('profiles')
            .select()
            .eq('id', user.id)
            .maybeSingle(); // devolve null se não achar
        usuarioLogado = linha == null ? null : Usuario.fromJson(linha);
      } catch (e) {
        debugPrint('Erro ao carregar perfil: $e');
        usuarioLogado = null;
      }
    }
    notifyListeners(); // avisa o main.dart para trocar de tela
  }

  /// Retorna null se deu certo, ou uma mensagem de erro.
  Future<String?> cadastrar({
    required String nome,
    required String email,
    required String senha,
  }) async {
    try {
      final resposta = await _db.auth.signUp(
        email: email.trim(),
        password: senha,
        data: {'nome': nome.trim()}, // o trigger do banco cria o perfil
      );

      if (resposta.session == null) {
        return 'Conta criada! Confirme o e-mail para entrar.';
      }
      await _carregarPerfil();
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'Erro inesperado: $e';
    }
  }

  Future<String?> entrar(String email, String senha) async {
    try {
      await _db.auth.signInWithPassword(email: email.trim(), password: senha);
      await _carregarPerfil();

      // Novo: se logou mas não achou o perfil, avisa em vez de ficar parado.
      if (usuarioLogado == null) {
        return 'Login feito, mas o perfil não foi encontrado na tabela profiles.';
      }
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return 'Erro inesperado: $e';
    }
  }

  Future<void> sair() async {
    await _db.auth.signOut(); // o listener acima atualiza o estado
  }
}
