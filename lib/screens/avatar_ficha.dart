import 'package:flutter/material.dart';

/// Avatar redondo de uma ficha: mostra a imagem (URL) ou, se não houver
/// ou falhar ao carregar, o ícone genérico de personagem/criatura.
class AvatarFicha extends StatelessWidget {
  final String url;
  final bool criatura;
  final double raio;

  const AvatarFicha({
    super.key,
    required this.url,
    this.criatura = false,
    this.raio = 20,
  });

  @override
  Widget build(BuildContext context) {
    final temImagem = url.isNotEmpty;
    return CircleAvatar(
      radius: raio,
      foregroundImage: temImagem ? NetworkImage(url) : null,
      // Se o link falhar, o ícone abaixo continua visível.
      onForegroundImageError: temImagem ? (_, __) {} : null,
      child: Icon(criatura ? Icons.pets : Icons.person, size: raio),
    );
  }
}