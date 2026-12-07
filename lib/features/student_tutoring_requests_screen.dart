import 'package:flutter/material.dart';

import '../models/tutoring_request.dart';
import '../services/auth_service.dart';
import '../services/tutoring_service.dart';

class StudentTutoringRequestsScreen extends StatefulWidget {
  const StudentTutoringRequestsScreen({super.key});

  @override
  State<StudentTutoringRequestsScreen> createState() =>
      _StudentTutoringRequestsScreenState();
}

class _StudentTutoringRequestsScreenState
    extends State<StudentTutoringRequestsScreen> {
  final TutoringService _service = TutoringService();
  String? _workingRequestId;

  Future<void> _act(TutoringRequest request, String action) async {
    setState(() => _workingRequestId = request.id);
    try {
      await _service.manageRequest(requestId: request.id, action: action);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Se actualizó el estado de la tutoría.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(AuthService.messageFor(error))));
    } finally {
      if (mounted) setState(() => _workingRequestId = null);
    }
  }

  Future<bool> _confirmCancel(TutoringRequest request) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Cancelar tutoría'),
            content: Text(
              '¿Quieres cancelar la tutoría de ${request.subject} con '
              '${request.tutorName}?',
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
        ) ??
        false;
  }

  Future<void> _cancel(TutoringRequest request) async {
    if (await _confirmCancel(request) && mounted) {
      await _act(request, 'cancel');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    if (user == null) {
      return const Center(child: Text('Inicia sesión para ver tus tutorías.'));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      children: [
        const Text(
          'Mis tutorías',
          style: TextStyle(
            color: Color(0xFF192236),
            fontSize: 27,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Consulta tus solicitudes y responde a los cambios de horario.',
          style: TextStyle(color: Color(0xFF71829C), height: 1.4),
        ),
        const SizedBox(height: 18),
        StreamBuilder<List<TutoringRequest>>(
          stream: _service.watchStudentRequests(user.uid),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _RequestsMessage(
                icon: Icons.cloud_off_outlined,
                message: AuthService.messageFor(snapshot.error!),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.data!.isEmpty) {
              return const _RequestsMessage(
                icon: Icons.event_note_outlined,
                message: 'Aún no has solicitado tutorías.',
              );
            }
            return Column(
              children: snapshot.data!
                  .map(
                    (request) => _StudentRequestCard(
                      request: request,
                      working: _workingRequestId == request.id,
                      onAcceptChange: () => _act(request, 'accept_proposal'),
                      onDeclineChange: () => _act(request, 'decline_proposal'),
                      onCancel: () => _cancel(request),
                    ),
                  )
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _StudentRequestCard extends StatelessWidget {
  const _StudentRequestCard({
    required this.request,
    required this.working,
    required this.onAcceptChange,
    required this.onDeclineChange,
    required this.onCancel,
  });

  final TutoringRequest request;
  final bool working;
  final VoidCallback onAcceptChange;
  final VoidCallback onDeclineChange;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final reschedulePending = request.status == 'reschedule_pending';
    final cancellable = const {
      'pending',
      'confirmed',
      'reschedule_pending',
    }.contains(request.status);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    request.subject,
                    style: const TextStyle(
                      color: Color(0xFF192236),
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                _RequestStatus(status: request.status),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              'Tutor: ${request.tutorName} · ${request.modality}',
              style: const TextStyle(color: Color(0xFF52657F)),
            ),
            const SizedBox(height: 5),
            Text(
              '${_formatDateTime(request.startsAt)} · '
              '\$${request.hourlyPrice.toStringAsFixed(2)}',
              style: const TextStyle(color: Color(0xFF52657F)),
            ),
            if (reschedulePending && request.proposedStartsAt != null) ...[
              const SizedBox(height: 10),
              Text(
                'Nuevo horario propuesto: '
                '${_formatDateTime(request.proposedStartsAt!)}',
                style: const TextStyle(
                  color: Color(0xFF4054B2),
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: working ? null : onAcceptChange,
                      child: const Text('Aceptar cambio'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: working ? null : onDeclineChange,
                      child: const Text('Mantener horario'),
                    ),
                  ),
                ],
              ),
            ],
            if (cancellable) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: working ? null : onCancel,
                  icon: const Icon(Icons.event_busy_outlined),
                  label: Text(
                    request.status == 'pending'
                        ? 'Cancelar solicitud'
                        : 'Cancelar tutoría',
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFB54747),
                  ),
                ),
              ),
            ],
            if (working) const LinearProgressIndicator(),
          ],
        ),
      ),
    );
  }
}

class _RequestStatus extends StatelessWidget {
  const _RequestStatus({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final (label, color, background) = switch (status) {
      'confirmed' => (
        'Confirmada',
        const Color(0xFF118568),
        const Color(0xFFE2F7F1),
      ),
      'rejected' => (
        'Rechazada',
        const Color(0xFFB54747),
        const Color(0xFFFFE7E7),
      ),
      'cancelled_by_tutor' => (
        'Cancelada por tutor',
        const Color(0xFFB54747),
        const Color(0xFFFFE7E7),
      ),
      'cancelled_by_student' => (
        'Cancelada',
        const Color(0xFF71829C),
        const Color(0xFFE9EEF5),
      ),
      'reschedule_pending' => (
        'Cambio propuesto',
        const Color(0xFF4054B2),
        const Color(0xFFE9EDFF),
      ),
      _ => ('Pendiente', const Color(0xFFAD6C00), const Color(0xFFFFF2D8)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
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

class _RequestsMessage extends StatelessWidget {
  const _RequestsMessage({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 38),
      child: Column(
        children: [
          Icon(icon, size: 44, color: const Color(0xFF94A3B8)),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }
}

String _formatDateTime(DateTime value) {
  const months = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '${value.day} ${months[value.month - 1]}, $hour:$minute';
}
