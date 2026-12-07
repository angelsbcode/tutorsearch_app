import '../models/tutor_model.dart';

class TutorRepository {
  // Declaramos e inicializamos tutorDemo aquí mismo
  final List<Tutor> tutorDemo = [
    const Tutor(
      id: '1',
      nombre: 'Maria Teresa',
      costo: 250.0,
      rutaImagen:
          'images/mariana.png', // Ajusta según tu asset o URLimages\mariana.png
      materia: 'Cálculo Diferencial',
      descripcion: 'Tutora especializada en cálculo y matemáticas avanzados.',
      calificacion: 4.9,
      resenas: 31,
      modalidad: 'Presencial',
      diasDisponibles: ['Lun', 'Mié'],
      horarios: ['Tarde'],
    ),
    const Tutor(
      id: '2',
      nombre: 'Mario Alberto Trejo',
      costo: 200.0,
      rutaImagen: 'images/alejandro.png',
      materia: 'Física I',
      descripcion: 'Clases prácticas enfocadas en resolución de problemas.',
      calificacion: 4.8,
      resenas: 24,
      modalidad: 'En línea',
      diasDisponibles: ['Mié'],
      horarios: ['Tarde', 'Noche'],
    ),
    const Tutor(
      id: '3',
      nombre: 'Lucía Hernández',
      costo: 220.0,
      rutaImagen: 'images/lucia.png',
      materia: 'Álgebra Lineal',
      descripcion: 'Asesorías de álgebra con ejercicios paso a paso.',
      calificacion: 4.7,
      resenas: 17,
      modalidad: 'Ambas',
      diasDisponibles: ['Lun', 'Vie'],
      horarios: ['Mañana', 'Tarde'],
    ),
  ];

  List<Tutor> obtenerTutor() {
    return tutorDemo;
  }
}
