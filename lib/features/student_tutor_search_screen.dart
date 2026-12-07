import 'package:flutter/material.dart';

import '../core/widgets/account_header.dart';
import '../models/tutor_model.dart';
import '../repositories/tutor_repository.dart';
import '../services/auth_service.dart';
import 'edit_profile_screen.dart';
import 'login_screen.dart';
import 'student_tutor_offerings_screen.dart';
import 'student_tutoring_requests_screen.dart';

class StudentTutorSearchScreen extends StatefulWidget {
  const StudentTutorSearchScreen({super.key});

  @override
  State<StudentTutorSearchScreen> createState() =>
      _StudentTutorSearchScreenState();
}

class _StudentTutorSearchScreenState extends State<StudentTutorSearchScreen> {
  int _selectedTab = 1;
  bool _signingOut = false;

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    try {
      await AuthService().signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(AuthService.messageFor(error))));
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  Future<void> _editProfile() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const EditProfileScreen()));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 12, 0),
              child: AccountHeader(
                signingOut: _signingOut,
                onSignOut: _signOut,
                onEditProfile: _editProfile,
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: _selectedTab,
                children: [
                  _StudentWelcome(
                    onSearch: () => setState(() => _selectedTab = 1),
                  ),
                  const StudentTutorOfferingsScreen(),
                  const StudentTutoringRequestsScreen(),
                  _StudentProfile(onEditProfile: _editProfile),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) => setState(() => _selectedTab = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Inicio',
          ),
          NavigationDestination(icon: Icon(Icons.search), label: 'Buscar'),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Mis tutorías',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

class TutorSearchContent extends StatefulWidget {
  const TutorSearchContent({super.key});

  @override
  State<TutorSearchContent> createState() => _TutorSearchContentState();
}

class _TutorSearchContentState extends State<TutorSearchContent> {
  final TutorRepository _repository = TutorRepository();
  final Set<String> _favorites = {};
  String _query = '';
  String _subject = 'Todas';
  String _schedule = 'Cualquier horario';
  String _modality = 'Cualquier modalidad';

  List<Tutor> get _filteredTutors {
    return _repository.obtenerTutor().where((tutor) {
      final matchesText =
          tutor.nombre.toLowerCase().contains(_query.toLowerCase()) ||
          tutor.materia.toLowerCase().contains(_query.toLowerCase());
      final matchesSubject = _subject == 'Todas' || tutor.materia == _subject;
      final matchesSchedule =
          _schedule == 'Cualquier horario' ||
          tutor.horarios.contains(_schedule);
      final matchesModality =
          _modality == 'Cualquier modalidad' ||
          tutor.modalidad == _modality ||
          tutor.modalidad == 'Ambas';

      return matchesText &&
          matchesSubject &&
          matchesSchedule &&
          matchesModality;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final subjects = [
      'Todas',
      ..._repository.obtenerTutor().map((tutor) => tutor.materia).toSet(),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
      children: [
        const Text(
          'Buscar tutor',
          style: TextStyle(
            color: Color(0xFF172033),
            fontSize: 28,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 20),
        TextField(
          onChanged: (value) => setState(() => _query = value.trim()),
          decoration: InputDecoration(
            hintText: 'Nombre o materia',
            prefixIcon: const Icon(Icons.search, color: Color(0xFF8A9BB5)),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 15),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFFDCE4EF)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFFDCE4EF)),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _SearchFilterButton(
                label: _subject == 'Todas' ? 'Materia' : _subject,
                options: subjects,
                onSelected: (value) => setState(() => _subject = value),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SearchFilterButton(
                label: _schedule == 'Cualquier horario' ? 'Horario' : _schedule,
                options: const [
                  'Cualquier horario',
                  'Mañana',
                  'Tarde',
                  'Noche',
                ],
                onSelected: (value) => setState(() => _schedule = value),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SearchFilterButton(
                label: _modality == 'Cualquier modalidad'
                    ? 'Modalidad'
                    : _modality,
                options: const [
                  'Cualquier modalidad',
                  'Presencial',
                  'En línea',
                  'Ambas',
                ],
                onSelected: (value) => setState(() => _modality = value),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          '${_filteredTutors.length} tutores disponibles',
          style: const TextStyle(color: Color(0xFF71829C), fontSize: 13),
        ),
        const SizedBox(height: 12),
        if (_filteredTutors.isEmpty)
          const _EmptySearchResults()
        else
          ..._filteredTutors.map(_buildTutorCard),
      ],
    );
  }

  Widget _buildTutorCard(Tutor tutor) {
    final favorite = _favorites.contains(tutor.id);
    final initials = tutor.nombre
        .split(' ')
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word[0])
        .join()
        .toUpperCase();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white,
      elevation: 1,
      shadowColor: const Color(0x140F2344),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(15, 14, 14, 13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: _avatarColor(tutor.id),
                  child: Text(
                    initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tutor.nombre,
                        style: const TextStyle(
                          color: Color(0xFF192236),
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        tutor.materia,
                        style: const TextStyle(
                          color: Color(0xFF7A8BA5),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: favorite ? 'Quitar de favoritos' : 'Guardar tutor',
                  onPressed: () => setState(() {
                    if (favorite) {
                      _favorites.remove(tutor.id);
                    } else {
                      _favorites.add(tutor.id);
                    }
                  }),
                  icon: Icon(
                    favorite ? Icons.favorite : Icons.favorite_border,
                    color: favorite
                        ? const Color(0xFF3F51B5)
                        : const Color(0xFF93A2B8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [_InfoPill(tutor.materia), _InfoPill(tutor.modalidad)],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.star, color: Color(0xFFFFB020), size: 17),
                const SizedBox(width: 3),
                Text(
                  '${tutor.calificacion.toStringAsFixed(1)}'
                  '${tutor.resenas > 0 ? ' (${tutor.resenas})' : ''}',
                  style: const TextStyle(
                    color: Color(0xFF29364A),
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 9),
                Text(
                  tutor.costoTexto,
                  style: const TextStyle(
                    color: Color(0xFF52657F),
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.circle, size: 7, color: Color(0xFF18B981)),
                const SizedBox(width: 5),
                Text(
                  tutor.diasDisponibles.isEmpty
                      ? 'Consulta disponibilidad'
                      : 'Libre ${tutor.diasDisponibles.join(', ')}',
                  style: const TextStyle(
                    color: Color(0xFF15966F),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchFilterButton extends StatelessWidget {
  const _SearchFilterButton({
    required this.label,
    required this.options,
    required this.onSelected,
  });

  final String label;
  final List<String> options;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      onSelected: onSelected,
      itemBuilder: (context) => options
          .map((option) => PopupMenuItem(value: option, child: Text(option)))
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFDCE4EF)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF394860), fontSize: 12),
              ),
            ),
            const Icon(Icons.keyboard_arrow_down, size: 17),
          ],
        ),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF1FF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(color: Color(0xFF4055C3), fontSize: 11),
      ),
    );
  }
}

class _EmptySearchResults extends StatelessWidget {
  const _EmptySearchResults();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 44),
      child: Column(
        children: [
          Icon(Icons.search_off, size: 42, color: Color(0xFF94A3B8)),
          SizedBox(height: 10),
          Text(
            'No encontramos tutores con esos filtros.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }
}

class _StudentWelcome extends StatelessWidget {
  const _StudentWelcome({required this.onSearch});

  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          const Icon(Icons.school_outlined, size: 52, color: Color(0xFF4659B8)),
          const SizedBox(height: 20),
          const Text(
            'Encuentra apoyo para tus materias',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Color(0xFF192236),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Busca tutores, compara sus perfiles y elige el horario que mejor te funcione.',
            style: TextStyle(color: Color(0xFF71829C), height: 1.5),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onSearch,
              icon: const Icon(Icons.search),
              label: const Text('Buscar tutor'),
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

class _StudentProfile extends StatelessWidget {
  const _StudentProfile({required this.onEditProfile});

  final VoidCallback onEditProfile;

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 20),
        const Text(
          'Perfil',
          style: TextStyle(
            color: Color(0xFF192236),
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 24),
        CircleAvatar(
          radius: 34,
          backgroundColor: const Color(0xFF4659B8),
          child: user?.photoURL == null
              ? Text(
                  (user?.displayName?.isNotEmpty ?? false)
                      ? user!.displayName![0].toUpperCase()
                      : 'U',
                  style: const TextStyle(color: Colors.white, fontSize: 24),
                )
              : ClipOval(
                  child: Image.network(
                    user!.photoURL!,
                    width: 68,
                    height: 68,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.person, size: 38, color: Colors.white),
                  ),
                ),
        ),
        const SizedBox(height: 12),
        Text(
          user?.displayName?.trim().isNotEmpty == true
              ? user!.displayName!
              : user?.email ?? 'Usuario TutorUP',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        Text(
          user?.email ?? '',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFF71829C)),
        ),
        const SizedBox(height: 28),
        OutlinedButton.icon(
          onPressed: onEditProfile,
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Editar perfil'),
        ),
      ],
    );
  }
}

Color _avatarColor(String id) {
  const colors = [
    Color(0xFF3949AB),
    Color(0xFF18836D),
    Color(0xFFC0522A),
    Color(0xFF7546A8),
  ];
  final index = int.tryParse(id);
  return colors[(index ?? 0) % colors.length];
}
