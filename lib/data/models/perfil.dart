class Perfil {
  final int id;
  final String? nombre;
  final String? apellido;
  final String? matricula;
  final String? fotoPath;
  final String? frase;

  const Perfil({
    this.id = 1,
    this.nombre,
    this.apellido,
    this.matricula,
    this.fotoPath,
    this.frase,
  });

  factory Perfil.fromMap(Map<String, dynamic> map) {
    return Perfil(
      id: map['id'] as int? ?? 1,
      nombre: map['nombre'] as String?,
      apellido: map['apellido'] as String?,
      matricula: map['matricula'] as String?,
      fotoPath: map['foto_path'] as String?,
      frase: map['frase'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'apellido': apellido,
      'matricula': matricula,
      'foto_path': fotoPath,
      'frase': frase,
    };
  }

  String get nombreCompleto {
    final parts = [nombre, apellido].where((p) => p != null && p.isNotEmpty);
    return parts.join(' ');
  }

  String get appId {
    final mat = matricula ?? '';
    return 'cielo_obs_$mat';
  }

  Perfil copyWith({
    String? nombre,
    String? apellido,
    String? matricula,
    String? fotoPath,
    String? frase,
  }) {
    return Perfil(
      id: id,
      nombre: nombre ?? this.nombre,
      apellido: apellido ?? this.apellido,
      matricula: matricula ?? this.matricula,
      fotoPath: fotoPath ?? this.fotoPath,
      frase: frase ?? this.frase,
    );
  }
}
