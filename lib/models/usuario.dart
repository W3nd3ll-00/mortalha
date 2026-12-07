class Usuario{
  final String id;
  final String nome;
  final String email;
  final bool isModerador;

  Usuario({
    required this.id,
    required this.nome,
    required this.email,
    this.isModerador = false,
  });

  factory Usuario.fromJson(Map<String, dynamic> json) => Usuario(
    id: json['id'],
    nome: json['nome'],
    email: json['email'],
    isModerador: json['is_moderador'] ?? false,
    );
    
}