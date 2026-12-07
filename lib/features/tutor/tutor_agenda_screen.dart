import 'package:flutter/material.dart';

import '../../core/core_theme.dart';
import '../../models/tutoring_request.dart';
import '../../services/auth_service.dart';
import '../../services/tutoring_service.dart';

class TutorAgendaScreen extends StatefulWidget {
  const TutorAgendaScreen({
    super.key,
    required this.requests,
    this.showCalendar = true,
  });

  final List<TutoringRequest> requests;
  final bool showCalendar;

  @override
  State<TutorAgendaScreen> createState() => _TutorAgendaScreenState();
}

class _TutorAgendaScreenState extends State<TutorAgendaScreen> {
  final TutoringService _service = TutoringService();
  late DateTime _weekStart;
  late DateTime _selectedDate;
  String? _workingRequestId;
  String _studentQuery = '';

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
    _selectedDate = today;
  }

  void _changeWeek(int amount) {
    setState(() {
      _weekStart = _weekStart.add(Duration(days: 7 * amount));
      _selectedDate = _weekStart;
    });
  }

  Future<void> _act(
    TutoringRequest request,
    String action, {
    DateTime? proposedStart,
  }) async {
    setState(() => _workingRequestId = request.id);
    try {
      await _service.manageRequest(
        requestId: request.id,
        action: action,
        proposedStartsAt: proposedStart,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            action == 'accept'
                ? 'Tutoría confirmada.'
                : action == 'reject'
                ? 'Solicitud rechazada.'
                : action == 'propose'
                ? 'Se envió la propuesta al alumno.'
                : 'Tutoría cancelada.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(AuthService.messageFor(error))));
    } finally {
      if (mounted) setState(() => _workingRequestId = null);
    }
  }

  Future<void> _proposeNewTime(TutoringRequest request) async {
    final now = DateTime.now();
    final firstDate = DateUtils.dateOnly(now);
    final initial = request.startsAt.isAfter(firstDate)
        ? DateUtils.dateOnly(request.startsAt)
        : firstDate;
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: firstDate.add(const Duration(days: 180)),
      selectableDayPredicate: (date) =>
          request.startInstantsForLocalDate(date).isNotEmpty,
    );
    if (selectedDate == null || !mounted) return;

    final starts = request.startInstantsForLocalDate(selectedDate);
    if (starts.isEmpty) return;

    final proposed = await showModalBottomSheet<DateTime>(
      context: context,
      useSafeArea: true,
      builder: (context) => _TimeChoiceSheet(starts: starts),
    );
    if (proposed == null || !mounted) return;
    await _act(request, 'propose', proposedStart: proposed);
  }

  Future<void> _cancel(TutoringRequest request) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancelar tutoría'),
        content: Text(
          '¿Quieres cancelar la tutoría de ${request.subject} con '
          '${request.studentName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancelar tutoría'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _act(request, 'cancel');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    if (user == null) {
      return const Center(child: Text('Inicia sesión para ver tu agenda.'));
    }

    final weekEnd = _weekStart.add(const Duration(days: 6));
    return StreamBuilder<List<TutoringRequest>>(
      stream: Stream<List<TutoringRequest>>.value(widget.requests),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _AgendaMessage(
            icon: Icons.cloud_off_outlined,
            message: AuthService.messageFor(snapshot.error!),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final allRequests = snapshot.data!;
        final dayRequests = allRequests
            .where(
              (request) => DateUtils.isSameDay(request.startsAt, _selectedDate),
            )
            .toList();
        final visibleRequests = widget.showCalendar
            ? dayRequests
            : allRequests.where(_matchesSearch).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
          children: [
            Text(
              widget.showCalendar ? 'Mi agenda' : 'Solicitudes de tutoría',
              style: AppTextStyles.tituloPagina,
            ),
            const SizedBox(height: 7),
            Text(
              widget.showCalendar
                  ? 'Revisa las solicitudes de tus alumnos y organiza tus tutorías.'
                  : 'Busca a los tutorados que solicitaron una de tus materias.',
              style: AppTextStyles.cuerpoSecundario,
            ),
            if (widget.showCalendar) ...[
              const SizedBox(height: 12),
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
              Row(
                children: List.generate(7, (index) {
                  final date = _weekStart.add(Duration(days: index));
                  final selected = DateUtils.isSameDay(date, _selectedDate);
                  final hasRequests = allRequests.any(
                    (request) => DateUtils.isSameDay(request.startsAt, date),
                  );
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: InkWell(
                        onTap: () => setState(() => _selectedDate = date),
                        borderRadius: BorderRadius.circular(15),
                        child: Container(
                          height: 60,
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primario
                                : AppColors.superficie,
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _weekdays[index],
                                style: TextStyle(
                                  color: selected
                                      ? AppColors.primarioClaro.withValues(
                                          alpha: 0.7,
                                        )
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
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (hasRequests)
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
            ] else ...[
              const SizedBox(height: AppSpacing.md),
              TextField(
                onChanged: (value) =>
                    setState(() => _studentQuery = value.trim().toLowerCase()),
                decoration: const InputDecoration(
                  hintText: 'Buscar por tutorado o materia',
                  prefixIcon: Icon(Icons.search),
                  filled: true,
                  fillColor: AppColors.superficie,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(
                      Radius.circular(AppRadii.md),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Text(
              widget.showCalendar
                  ? 'Solicitudes y tutorías · ${_formatDate(_selectedDate)}'
                  : 'Solicitudes (${visibleRequests.length})',
              style: const TextStyle(
                color: AppColors.textoPrincipal,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            if (visibleRequests.isEmpty)
              const _AgendaMessage(
                icon: Icons.event_available_outlined,
                message: 'No hay solicitudes que coincidan.',
              )
            else
              ...visibleRequests.map(
                (request) => _TutorRequestCard(
                  request: request,
                  working: _workingRequestId == request.id,
                  onAccept: () => _act(request, 'accept'),
                  onReject: () => _act(request, 'reject'),
                  onPropose: () => _proposeNewTime(request),
                  onCancel: () => _cancel(request),
                ),
              ),
          ],
        );
      },
    );
  }

  bool _matchesSearch(TutoringRequest request) {
    if (_studentQuery.isEmpty) return true;
    return request.studentName.toLowerCase().contains(_studentQuery) ||
        request.studentEmail.toLowerCase().contains(_studentQuery) ||
        request.subject.toLowerCase().contains(_studentQuery);
  }
}

class _TutorRequestCard extends StatelessWidget {
  const _TutorRequestCard({
    required this.request,
    required this.working,
    required this.onAccept,
    required this.onReject,
    required this.onPropose,
    required this.onCancel,
  });

  final TutoringRequest request;
  final bool working;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onPropose;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final pending = request.status == 'pending';
    final confirmed = request.status == 'confirmed';
    final waitingForStudent = request.status == 'reschedule_pending';
    final active = pending || confirmed || waitingForStudent;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: AppColors.superficie,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    request.subject,
                    style: const TextStyle(
                      color: AppColors.textoPrincipal,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                _TutorStatus(status: request.status),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Tutorado: ${request.studentName}',
              style: const TextStyle(
                color: AppColors.textoPrincipal,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (request.studentEmail.isNotEmpty)
              Text(
                request.studentEmail,
                style: const TextStyle(
                  color: AppColors.textoSecundario,
                  fontSize: 12,
                ),
              ),
            const SizedBox(height: 7),
            Text(
              '${_formatDateTime(request.startsAt)} · ${request.modality} · '
              '\$${request.hourlyPrice.toStringAsFixed(2)}',
              style: AppTextStyles.cuerpoMedio,
            ),
            if (waitingForStudent && request.proposedStartsAt != null) ...[
              const SizedBox(height: 8),
              Text(
                'Esperando respuesta al horario propuesto: '
                '${_formatDateTime(request.proposedStartsAt!)}',
                style: const TextStyle(color: AppColors.primario),
              ),
            ],
            if (pending) ...[
              const SizedBox(height: 11),
              Wrap(
                spacing: 7,
                children: [
                  FilledButton(
                    onPressed: working ? null : onAccept,
                    child: const Text('Aceptar'),
                  ),
                  OutlinedButton(
                    onPressed: working ? null : onReject,
                    child: const Text('Rechazar'),
                  ),
                  OutlinedButton.icon(
                    onPressed: working ? null : onPropose,
                    icon: const Icon(Icons.schedule, size: 17),
                    label: const Text('Proponer horario'),
                  ),
                ],
              ),
            ],
            if (confirmed) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 7,
                children: [
                  OutlinedButton.icon(
                    onPressed: working ? null : onPropose,
                    icon: const Icon(Icons.edit_calendar_outlined, size: 17),
                    label: const Text('Reprogramar'),
                  ),
                  TextButton.icon(
                    onPressed: working ? null : onCancel,
                    icon: const Icon(Icons.event_busy_outlined),
                    label: const Text('Cancelar'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.error,
                    ),
                  ),
                ],
              ),
            ],
            if (waitingForStudent) ...[
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: working ? null : onCancel,
                icon: const Icon(Icons.event_busy_outlined),
                label: const Text('Cancelar tutoría'),
                style: TextButton.styleFrom(foregroundColor: AppColors.error),
              ),
            ],
            if (working) const LinearProgressIndicator(),
            if (!active && request.status != 'pending') ...[
              const SizedBox(height: 5),
              Text(
                request.status == 'rejected'
                    ? 'La solicitud fue rechazada.'
                    : request.status == 'cancelled_by_tutor'
                    ? 'Cancelada por el tutor.'
                    : 'El alumno canceló esta tutoría.',
                style: const TextStyle(
                  color: AppColors.textoSecundario,
                  fontSize: 12,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TutorStatus extends StatelessWidget {
  const _TutorStatus({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, color, background) = switch (status) {
      'confirmed' => ('Confirmada', AppColors.exito, AppColors.exitoSuave),
      'rejected' => ('Rechazada', AppColors.error, AppColors.errorSuave),
      'cancelled_by_tutor' => (
        'Cancelada',
        AppColors.error,
        AppColors.errorSuave,
      ),
      'cancelled_by_student' => (
        'Cancelada por alumno',
        AppColors.textoSecundario,
        AppColors.superficieSuave,
      ),
      'reschedule_pending' => (
        'Esperando alumno',
        AppColors.primario,
        AppColors.primarioSuave,
      ),
      _ => (
        'Nueva solicitud',
        AppColors.advertencia,
        AppColors.advertenciaSuave,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _TimeChoiceSheet extends StatelessWidget {
  const _TimeChoiceSheet({required this.starts});

  final List<DateTime> starts;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: starts
            .map(
              (start) => ActionChip(
                label: Text(_formatTime(start)),
                onPressed: () => Navigator.pop(context, start),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _AgendaMessage extends StatelessWidget {
  const _AgendaMessage({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 12),
      child: Column(
        children: [
          Icon(icon, size: 42, color: AppColors.textoDeshabilitado),
          const SizedBox(height: 9),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.cuerpoSecundario,
          ),
        ],
      ),
    );
  }
}

String _formatDate(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/'
    '${value.month.toString().padLeft(2, '0')}';

String _formatDateTime(DateTime value) =>
    '${_formatDate(value)} · ${_formatTime(value)}';

String _formatTime(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:'
    '${value.minute.toString().padLeft(2, '0')}';
