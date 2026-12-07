import 'package:flutter/material.dart';

import '../../core/core_theme.dart';
import '../../core/widgets/account_header.dart';
import '../../models/tutor_model.dart';
import '../../repositories/tutor_repository.dart';
import '../../services/auth_service.dart';
import '../shared/edit_profile_screen.dart';
import '../auth/login_screen.dart';
import '../student/student_tutor_offerings_screen.dart';
import 'tutor_agenda_screen.dart';
import 'tutor_offerings_screen.dart';
import 'student_tutor_offerings_screen.dart';

class TutorHomeScreen extends StatefulWidget {
  const TutorHomeScreen({
    super.key,
    this.allowModeSwitch = false,
  });

  final bool allowModeSwitch;

  @override
  State<TutorHomeScreen> createState() => _TutorHomeScreenState();
}

class _TutorHomeScreenState extends State<TutorHomeScreen> {
  int _selectedTab = 0;
  TutorFilters _filters = const TutorFilters();
  bool _signingOut = false;

  Future<void> _editProfile() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const EditProfileScreen()));
    if (mounted) setState(() {});
  }

  Future<void> _editFilters() async {
    final filters = await showModalBottomSheet<TutorFilters>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.transparente,
      builder: (context) => TutorFiltersSheet(initialFilters: _filters),
    );
    if (filters != null && mounted) {
      setState(() => _filters = filters);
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

  void _switchMode() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) => const RoleModeSelectionScreen(),
      ),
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
                  _TutorRecommendations(
                    filters: _filters,
                    onEditFilters: _editFilters,
                    onBrowseAll: () => setState(() => _selectedTab = 2),
                  ),
                  const TutorOfferingsScreen(),
                  const StudentTutorOfferingsScreen(),
                  const TutorAgendaScreen(),
                  _TutorProfile(onEditProfile: _editProfile),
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
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            label: 'Mis materias',
          ),
          NavigationDestination(icon: Icon(Icons.search), label: 'Buscar'),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Agenda',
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

class TutorFilters {
  const TutorFilters({
    this.subject = 'Todas',
    this.days = const {},
    this.schedule = 'Cualquier horario',
    this.modality = 'Ambas',
  });

  final String subject;
  final Set<String> days;
  final String schedule;
  final String modality;

  bool matches(Tutor tutor) {
    final matchesSubject = subject == 'Todas' || tutor.materia == subject;
    final matchesDays =
        days.isEmpty || days.any(tutor.diasDisponibles.contains);
    final matchesSchedule =
        schedule == 'Cualquier horario' || tutor.horarios.contains(schedule);
    final matchesModality =
        modality == 'Ambas' ||
        tutor.modalidad == modality ||
        tutor.modalidad == 'Ambas';
    return matchesSubject && matchesDays && matchesSchedule && matchesModality;
  }
}

class TutorFiltersSheet extends StatefulWidget {
  const TutorFiltersSheet({super.key, required this.initialFilters});

  final TutorFilters initialFilters;

  @override
  State<TutorFiltersSheet> createState() => _TutorFiltersSheetState();
}

class _TutorFiltersSheetState extends State<TutorFiltersSheet> {
  static const _days = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
  static const _schedules = ['Mañana', 'Tarde', 'Noche'];
  static const _subjects = [
    'Cálculo Diferencial',
    'Física I',
    'Álgebra Lineal',
  ];

  late String _subject;
  late Set<String> _daysSelected;
  late String _schedule;
  late String _modality;
  final _tutors = TutorRepository().obtenerTutor();

  @override
  void initState() {
    super.initState();
    _subject = widget.initialFilters.subject;
    _daysSelected = {...widget.initialFilters.days};
    _schedule = widget.initialFilters.schedule;
    _modality = widget.initialFilters.modality;
  }

  TutorFilters get _value => TutorFilters(
    subject: _subject,
    days: _daysSelected,
    schedule: _schedule,
    modality: _modality,
  );

  int get _resultCount => _tutors.where(_value.matches).length;

  void _clear() {
    setState(() {
      _subject = 'Todas';
      _daysSelected.clear();
      _schedule = 'Cualquier horario';
      _modality = 'Ambas';
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.fromLTRB(
          22,
          12,
          22,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        decoration: const BoxDecoration(
          color: AppColors.superficie,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borde,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 17),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Filtros',
                      style: TextStyle(
                        color: AppColors.textoPrincipal,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar filtros',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const _FilterSectionTitle('Materia'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _outlinedChoice(
                    'Todas',
                    selected: _subject == 'Todas',
                    onTap: () => setState(() => _subject = 'Todas'),
                  ),
                  ..._subjects.map(
                    (subject) => _outlinedChoice(
                      subject,
                      selected: _subject == subject,
                      onTap: () => setState(() => _subject = subject),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 21),
              const _FilterSectionTitle('Días'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 7,
                children: _days.map((day) {
                  final selected = _daysSelected.contains(day);
                  return ChoiceChip(
                    label: Text(day),
                    selected: selected,
                    onSelected: (value) => setState(() {
                      if (value) {
                        _daysSelected.add(day);
                      } else {
                        _daysSelected.remove(day);
                      }
                    }),
                    selectedColor: AppColors.primario,
                    backgroundColor: AppColors.superficie,
                    labelStyle: TextStyle(
                      color: selected
                          ? AppColors.superficie
                          : AppColors.textoMedio,
                      fontWeight: FontWeight.w600,
                    ),
                    side: BorderSide(
                      color: selected ? AppColors.primario : AppColors.borde,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              const _FilterSectionTitle('Franja horaria'),
              const SizedBox(height: 10),
              Row(
                children: _schedules.map((schedule) {
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: _scheduleChoice(schedule),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              const _FilterSectionTitle('Modalidad'),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'Presencial', label: Text('Presencial')),
                  ButtonSegment(value: 'En línea', label: Text('En línea')),
                  ButtonSegment(value: 'Ambas', label: Text('Ambas')),
                ],
                selected: {_modality},
                onSelectionChanged: (selection) =>
                    setState(() => _modality = selection.first),
                showSelectedIcon: false,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _clear,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        side: const BorderSide(
                          color: AppColors.primario,
                          width: 1.5,
                        ),
                        foregroundColor: AppColors.primario,
                      ),
                      child: const Text('Limpiar'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, _value),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        backgroundColor: AppColors.primario,
                      ),
                      child: Text('Aplicar ($_resultCount resultados)'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _scheduleChoice(String schedule) {
    final selected = _schedule == schedule;
    final hours = switch (schedule) {
      'Mañana' => '8:00 a 12:00',
      'Tarde' => '12:00 a 18:00',
      _ => '18:00 a 21:00',
    };

    return InkWell(
      onTap: () => setState(() {
        _schedule = selected ? 'Cualquier horario' : schedule;
      }),
      borderRadius: BorderRadius.circular(15),
      child: Container(
        height: 68,
        decoration: BoxDecoration(
          color: selected ? AppColors.primarioSuave : AppColors.superficie,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: selected ? AppColors.primario : AppColors.borde,
            width: selected ? 1.7 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              schedule,
              style: TextStyle(
                color: selected ? AppColors.primario : AppColors.textoMedio,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              hours,
              style: const TextStyle(
                color: AppColors.textoSecundario,
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _outlinedChoice(
    String label, {
    required bool selected,
    required VoidCallback onTap,
  }) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        foregroundColor: selected ? AppColors.primario : AppColors.textoMedio,
        side: BorderSide(
          color: selected ? AppColors.primario : AppColors.borde,
          width: selected ? 1.6 : 1,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      ),
      child: Text(label),
    );
  }
}

class _TutorRecommendations extends StatelessWidget {
  const _TutorRecommendations({
    required this.filters,
    required this.onEditFilters,
    required this.onBrowseAll,
  });

  final TutorFilters filters;
  final VoidCallback onEditFilters;
  final VoidCallback onBrowseAll;

  @override
  Widget build(BuildContext context) {
    final tutors =
        TutorRepository().obtenerTutor().where(filters.matches).toList()
          ..sort((a, b) => b.calificacion.compareTo(a.calificacion));

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 18),
            children: [
              const Text(
                'Tutores para ti',
                style: TextStyle(
                  color: AppColors.textoPrincipal,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 19),
              _SearchSummary(filters: filters, onEdit: onEditFilters),
              const SizedBox(height: 24),
              const Text(
                'Perfiles con mejor calificación',
                style: TextStyle(
                  color: AppColors.textoSecundario,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
              if (tutors.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 45),
                  child: Text(
                    'No hay tutores que coincidan. Prueba cambiando los filtros.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.cuerpoSecundario,
                  ),
                )
              else
                ...tutors.map(_RecommendationCard.new),
            ],
          ),
        ),
        Container(
          color: AppColors.superficie,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton(
              onPressed: onBrowseAll,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primario,
                side: const BorderSide(color: AppColors.primario),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Ver todos los tutores',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchSummary extends StatelessWidget {
  const _SearchSummary({required this.filters, required this.onEdit});

  final TutorFilters filters;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final subject = filters.subject == 'Todas'
        ? 'todas tus materias'
        : filters.subject;
    final days = filters.days.isEmpty
        ? 'Cualquier día'
        : filters.days.join(' y ');
    final schedule = filters.schedule == 'Cualquier horario'
        ? ''
        : ' · ${filters.schedule}';

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: AppColors.superficie,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: AppColors.sombra,
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Buscas ayuda en',
                  style: TextStyle(
                    color: AppColors.textoTerciario,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subject,
                  style: const TextStyle(
                    color: AppColors.textoPrincipal,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '$days$schedule',
                  style: const TextStyle(
                    color: AppColors.textoSecundario,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: onEdit,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primario,
              side: const BorderSide(color: AppColors.primario),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Editar'),
          ),
        ],
      ),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard(this.tutor);

  final Tutor tutor;

  @override
  Widget build(BuildContext context) {
    final ratingProgress = (tutor.calificacion / 5).clamp(0.0, 1.0);
    final initials = tutor.nombre
        .split(' ')
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word[0])
        .join()
        .toUpperCase();

    return Card(
      margin: const EdgeInsets.only(bottom: 13),
      color: AppColors.superficie,
      elevation: 1,
      shadowColor: AppColors.sombra,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.primario,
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
                        '${tutor.calificacion.toStringAsFixed(1)}'
                        ' · ${tutor.modalidad}',
                        style: const TextStyle(
                          color: AppColors.textoTerciario,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.exitoSuave,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    '${tutor.calificacion.toStringAsFixed(1)} ★',
                    style: const TextStyle(
                      color: AppColors.exito,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: ratingProgress,
                minHeight: 6,
                backgroundColor: AppColors.bordeSuave,
                color: AppColors.exito,
              ),
            ),
            const SizedBox(height: 13),
            Row(
              children: [
                const Text(
                  'Disponible',
                  style: TextStyle(
                    color: AppColors.textoTerciario,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    children: [
                      _MatchPill(
                        tutor.diasDisponibles.isEmpty
                            ? 'Consulta horario'
                            : '${tutor.diasDisponibles.first} ${tutor.horarios.isEmpty ? '' : tutor.horarios.first}',
                      ),
                      Text(
                        tutor.costoTexto,
                        style: const TextStyle(
                          color: AppColors.textoSecundario,
                          fontSize: 11,
                        ),
                      ),
                    ],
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

class _MatchPill extends StatelessWidget {
  const _MatchPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.exitoSuave,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.exito,
          fontWeight: FontWeight.w600,
          fontSize: 10,
        ),
      ),
    );
  }
}

class _FilterSectionTitle extends StatelessWidget {
  const _FilterSectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.textoPrincipal,
        fontWeight: FontWeight.w700,
        fontSize: 14,
      ),
    );
  }
}

class _TutorAgenda extends StatefulWidget {
  const _TutorAgenda();

  @override
  State<_TutorAgenda> createState() => _TutorAgendaState();
}

class _TutorAgendaState extends State<_TutorAgenda> {
  late DateTime _weekStart;
  late DateTime _selectedDate;
  late List<_AgendaSession> _sessions;

  static const _weekdays = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
  static const _months = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  @override
  void initState() {
    super.initState();
    final today = DateUtils.dateOnly(DateTime.now());
    _weekStart = today.subtract(Duration(days: today.weekday - 1));
    _selectedDate = _weekStart.add(const Duration(days: 1));
    _sessions = [
      _AgendaSession(
        date: _weekStart.add(const Duration(days: 1)),
        subject: 'Cálculo Diferencial',
        student: 'María Ruiz',
        time: '16:00 a 17:00',
        status: 'Confirmada',
        modality: 'Presencial',
      ),
      _AgendaSession(
        date: _weekStart.add(const Duration(days: 2)),
        subject: 'Bases de Datos',
        student: 'Carlos Mendoza',
        time: '18:00',
        status: 'Pendiente',
        modality: 'En línea',
      ),
      _AgendaSession(
        date: _weekStart.add(const Duration(days: 4)),
        subject: 'Álgebra Lineal',
        student: 'Daniela Cruz',
        time: '17:00',
        status: 'Confirmada',
        modality: 'Presencial',
      ),
    ];
  }

  void _changeWeek(int amount) {
    setState(() {
      _weekStart = _weekStart.add(Duration(days: 7 * amount));
      _selectedDate = _weekStart;
    });
  }

  Future<void> _reschedule(_AgendaSession session) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: session.date.isBefore(DateTime.now())
          ? DateTime.now()
          : session.date,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (selected == null || !mounted) return;

    setState(() {
      session.date = DateUtils.dateOnly(selected);
      _selectedDate = session.date;
      _weekStart = session.date.subtract(
        Duration(days: session.date.weekday - 1),
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sesión reprogramada en esta agenda.')),
    );
  }

  Future<void> _cancel(_AgendaSession session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancelar sesión'),
        content: const Text('¿Quieres marcar esta sesión como cancelada?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancelar sesión'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => session.status = 'Cancelada');
  }

  @override
  Widget build(BuildContext context) {
    final weekEnd = _weekStart.add(const Duration(days: 6));
    final sessions = _sessions
        .where((session) => DateUtils.isSameDay(session.date, _selectedDate))
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 30, 20, 22),
      children: [
        const Text(
          'Mi agenda',
          style: TextStyle(
            color: AppColors.textoPrincipal,
            fontSize: 27,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 17),
        Row(
          children: [
            IconButton(
              onPressed: () => _changeWeek(-1),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                '${_weekStart.day} a ${weekEnd.day} de '
                '${_months[weekEnd.month - 1]}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textoPrincipal,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              onPressed: () => _changeWeek(1),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        const SizedBox(height: 7),
        Row(
          children: List.generate(7, (index) {
            final date = _weekStart.add(Duration(days: index));
            final selected = DateUtils.isSameDay(date, _selectedDate);
            final hasSession = _sessions.any(
              (session) => DateUtils.isSameDay(session.date, date),
            );
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: InkWell(
                  onTap: () => setState(() => _selectedDate = date),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 61,
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primario
                          : AppColors.superficie,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.sombra,
                          blurRadius: 8,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _weekdays[index],
                          style: TextStyle(
                            color: selected
                                ? AppColors.primarioClaro.withValues(alpha: 0.7)
                                : AppColors.textoTerciario,
                            fontSize: 10,
                          ),
                        ),
                        Text(
                          '${date.day}',
                          style: TextStyle(
                            color: selected
                                ? AppColors.superficie
                                : AppColors.textoPrincipal,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (hasSession)
                          Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.superficie
                                  : AppColors.primario,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 24),
        const Text(
          'Próximas sesiones',
          style: TextStyle(
            color: AppColors.textoPrincipal,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        if (sessions.isEmpty)
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: AppColors.superficie,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Text(
              'No tienes sesiones para este día.',
              textAlign: TextAlign.center,
              style: AppTextStyles.cuerpoSecundario,
            ),
          )
        else
          ...sessions.map(
            (session) => _AgendaSessionCard(
              session: session,
              onReschedule: () => _reschedule(session),
              onCancel: () => _cancel(session),
            ),
          ),
      ],
    );
  }
}

class _AgendaSession {
  _AgendaSession({
    required this.date,
    required this.subject,
    required this.student,
    required this.time,
    required this.status,
    required this.modality,
  });

  DateTime date;
  final String subject;
  final String student;
  final String time;
  String status;
  final String modality;
}

class _AgendaSessionCard extends StatelessWidget {
  const _AgendaSessionCard({
    required this.session,
    required this.onReschedule,
    required this.onCancel,
  });

  final _AgendaSession session;
  final VoidCallback onReschedule;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final isCancelled = session.status == 'Cancelada';
    final isPending = session.status == 'Pendiente';
    final statusColor = isCancelled
        ? AppColors.error
        : isPending
        ? AppColors.advertencia
        : AppColors.exito;
    final statusBackground = isCancelled
        ? AppColors.errorSuave
        : isPending
        ? AppColors.advertenciaSuave
        : AppColors.exitoSuave;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shadowColor: AppColors.sombra,
      color: AppColors.superficie,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19)),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 47,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.primarioSuave,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _weekdayShort(session.date.weekday),
                        style: const TextStyle(
                          color: AppColors.primario,
                          fontSize: 10,
                        ),
                      ),
                      Text(
                        '${session.date.day}',
                        style: const TextStyle(
                          color: AppColors.primarioOscuro,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.subject,
                        style: const TextStyle(
                          color: AppColors.textoPrincipal,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${session.student} · ${session.time} · ${session.modality}',
                        style: const TextStyle(
                          color: AppColors.textoSecundario,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusBackground,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    session.status,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (!isCancelled) ...[
              const SizedBox(height: 13),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onReschedule,
                      child: const Text(
                        'Reprogramar',
                        style: TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onCancel,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.bordeSuave),
                      ),
                      child: const Text(
                        'Cancelar',
                        style: TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _weekdayShort(int weekday) {
  return const ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'][weekday - 1];
}

class _TutorProfile extends StatelessWidget {
  const _TutorProfile({required this.onEditProfile});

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
