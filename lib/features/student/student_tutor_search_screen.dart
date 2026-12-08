import 'package:flutter/material.dart';

import '../../core/core_theme.dart';
import '../../core/widgets/account_header.dart';
import '../../models/tutoring_cart_item.dart';
import '../../models/tutor_model.dart';
import '../../repositories/tutor_repository.dart';
import '../../services/auth_service.dart';
import '../../services/tutoring_service.dart';
import '../shared/edit_profile_screen.dart';
import '../auth/login_screen.dart';
import 'student_tutor_offerings_screen.dart';
import 'student_tutoring_cart_screen.dart';
import 'student_tutoring_requests_screen.dart';
import '../role_mode_selection_screen.dart';

class StudentTutorSearchScreen extends StatefulWidget {
  const StudentTutorSearchScreen({super.key, this.allowModeSwitch = false});

  final bool allowModeSwitch;

  @override
  State<StudentTutorSearchScreen> createState() =>
      _StudentTutorSearchScreenState();
}

class _StudentTutorSearchScreenState extends State<StudentTutorSearchScreen> {
  int _selectedTab = 1;
  bool _signingOut = false;
  bool _submittingCart = false;
  final List<TutoringCartItem> _cartItems = [];
  final TutoringService _tutoringService = TutoringService();

  void _addToCart(TutoringCartItem item) {
    if (_cartItems.any((existing) => existing.conflictsWith(item))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ya tienes otra tutoría en ese horario en el carrito.'),
        ),
      );
      return;
    }

    setState(() => _cartItems.add(item));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tutoría agregada al carrito.')),
    );
  }

  void _removeFromCart(String itemId) {
    setState(() => _cartItems.removeWhere((item) => item.id == itemId));
  }

  Future<void> _submitCart() async {
    if (_submittingCart || _cartItems.isEmpty) return;

    setState(() => _submittingCart = true);
    var sentCount = 0;
    Object? failure;
    try {
      for (final item in List<TutoringCartItem>.of(_cartItems)) {
        try {
          await _tutoringService.requestTutoring(
            offering: item.offering,
            startsAt: item.startsAt,
          );
        } catch (error) {
          failure = error;
          break;
        }

        if (!mounted) return;
        setState(() {
          _cartItems.removeWhere((cartItem) => cartItem.id == item.id);
        });
        sentCount++;
      }

      if (!mounted) return;
      final message = failure == null
          ? 'Se enviaron $sentCount solicitudes. No se realizó ningún cobro.'
          : sentCount == 0
          ? AuthService.messageFor(failure)
          : 'Se enviaron $sentCount solicitudes; las demás siguen en el '
                'carrito. ${AuthService.messageFor(failure)}';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _submittingCart = false);
    }
  }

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

  void _switchMode() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const RoleModeSelectionScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.fondo,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 12, 0),
              child: AccountHeader(
                signingOut: _signingOut,
                onSignOut: _signOut,
                onEditProfile: _editProfile,
                onSwitchMode: widget.allowModeSwitch ? _switchMode : null,
              ),
            ),
            Expanded(
              child: IndexedStack(
                index: _selectedTab,
                children: [
                  _StudentWelcome(
                    onSearch: () => setState(() => _selectedTab = 1),
                  ),
                  StudentTutorOfferingsScreen(onAddToCart: _addToCart),
                  StudentTutoringCartScreen(
                    items: List.unmodifiable(_cartItems),
                    submitting: _submittingCart,
                    onRemove: _removeFromCart,
                    onSubmit: _submitCart,
                  ),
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
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Inicio',
          ),
          NavigationDestination(icon: Icon(Icons.search), label: 'Buscar'),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _cartItems.isNotEmpty,
              label: Text('${_cartItems.length}'),
              child: Icon(Icons.shopping_cart_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: _cartItems.isNotEmpty,
              label: Text('${_cartItems.length}'),
              child: Icon(Icons.shopping_cart),
            ),
            label: 'Carrito',
          ),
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
            color: AppColors.textoPrincipal,
            fontSize: 28,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 20),
        TextField(
          onChanged: (value) => setState(() => _query = value.trim()),
          decoration: InputDecoration(
            hintText: 'Nombre o materia',
            prefixIcon: const Icon(
              Icons.search,
              color: AppColors.textoTerciario,
            ),
            filled: true,
            fillColor: AppColors.superficie,
            contentPadding: const EdgeInsets.symmetric(vertical: 15),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.borde),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppColors.borde),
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
          style: const TextStyle(
            color: AppColors.textoSecundario,
            fontSize: 13,
          ),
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
      color: AppColors.superficie,
      elevation: 1,
      shadowColor: AppColors.sombra,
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
                      color: AppColors.superficie,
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
                          color: AppColors.textoPrincipal,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        tutor.materia,
                        style: const TextStyle(
                          color: AppColors.textoSecundario,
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
                        ? AppColors.primario
                        : AppColors.textoTerciario,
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
                const Icon(Icons.star, color: AppColors.estrella, size: 17),
                const SizedBox(width: 3),
                Text(
                  '${tutor.calificacion.toStringAsFixed(1)}'
                  '${tutor.resenas > 0 ? ' (${tutor.resenas})' : ''}',
                  style: const TextStyle(
                    color: AppColors.textoPrincipal,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 9),
                Text(
                  tutor.costoTexto,
                  style: const TextStyle(
                    color: AppColors.textoMedio,
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
                const Icon(Icons.circle, size: 7, color: AppColors.exito),
                const SizedBox(width: 5),
                Text(
                  tutor.diasDisponibles.isEmpty
                      ? 'Consulta disponibilidad'
                      : 'Libre ${tutor.diasDisponibles.join(', ')}',
                  style: const TextStyle(color: AppColors.exito, fontSize: 11),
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
          color: AppColors.superficie,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borde),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textoMedio,
                  fontSize: 12,
                ),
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
        color: AppColors.primarioSuave,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(color: AppColors.primario, fontSize: 11),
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
          Icon(Icons.search_off, size: 42, color: AppColors.textoDeshabilitado),
          SizedBox(height: 10),
          Text(
            'No encontramos tutores con esos filtros.',
            textAlign: TextAlign.center,
            style: AppTextStyles.cuerpoSecundario,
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
          const Icon(
            Icons.school_outlined,
            size: 52,
            color: AppColors.primario,
          ),
          const SizedBox(height: 20),
          const Text(
            'Encuentra apoyo para tus materias',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: AppColors.textoPrincipal,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Busca tutores, compara sus perfiles y elige el horario que mejor te funcione.',
            style: TextStyle(color: AppColors.textoSecundario, height: 1.5),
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
            color: AppColors.textoPrincipal,
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 24),
        CircleAvatar(
          radius: 34,
          backgroundColor: AppColors.primario,
          child: user?.photoURL == null
              ? Text(
                  (user?.displayName?.isNotEmpty ?? false)
                      ? user!.displayName![0].toUpperCase()
                      : 'U',
                  style: const TextStyle(
                    color: AppColors.superficie,
                    fontSize: 24,
                  ),
                )
              : ClipOval(
                  child: Image.network(
                    user!.photoURL!,
                    width: 68,
                    height: 68,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.person,
                      size: 38,
                      color: AppColors.superficie,
                    ),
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
          style: AppTextStyles.cuerpoSecundario,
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
  final index = int.tryParse(id);
  return AppColors.coloresAvatar[(index ?? 0) % AppColors.coloresAvatar.length];
}
