class Tutor {
  final String nombre;
  final double costo;
  final String rutaImagen;
  final String materia;
  final String descripcion;
  final String id;
  final double calificacion;
  final int resenas;
  final String modalidad;
  final List<String> diasDisponibles;
  final List<String> horarios;

  const Tutor({
    required this.id,
    required this.nombre,
    required this.costo,
    required this.rutaImagen,
    required this.materia,
    required this.descripcion,
    this.calificacion = 4.8,
    this.resenas = 0,
    this.modalidad = 'Presencial',
    this.diasDisponibles = const [],
    this.horarios = const [],
  });

  String get costoTexto => '\$${costo.toStringAsFixed(0)}';

  factory Tutor.fromMap(String id, Map<String, dynamic> data) {
    final dias = data['diasDisponibles'];
    final horarios = data['horarios'];

    return Tutor(
      id: id,
      nombre: data['nombre'] as String? ?? 'Sin nombre',
      costo: (data['costo'] as num?)?.toDouble() ?? 0,
      rutaImagen: data['rutaImagen'] as String? ?? 'Sin imagen',
      materia: data['materia'] as String? ?? 'Sin categoría',
      descripcion: data['descripcion'] as String? ?? 'Sin descripción',
      calificacion: (data['calificacion'] as num?)?.toDouble() ?? 4.8,
      resenas: (data['resenas'] as num?)?.toInt() ?? 0,
      modalidad: data['modalidad'] as String? ?? 'Presencial',
      diasDisponibles: dias is List
          ? dias.whereType<String>().toList()
          : const [],
      horarios: horarios is List
          ? horarios.whereType<String>().toList()
          : const [],
    );
  }
}
