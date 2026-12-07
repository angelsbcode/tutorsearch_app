import 'package:flutter/material.dart';

import '../core/core_theme.dart';
import '../models/tutor_offering.dart';
import '../models/tutoring_request.dart';
import '../services/auth_service.dart';

class TutorDashboardScreen extends StatelessWidget {
  const TutorDashboardScreen({
    super.key,
    required this.requests,
    required this.offeringsStream,
    required this.onViewSubjects,
    required this.onViewRequests,
  });

  final List<TutoringRequest> requests;
  final Stream<List<TutorOffering>> offeringsStream;
  final VoidCallback onViewSubjects;
  final VoidCallback onViewRequests;

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    if (user == null) {
      return const Center(child: Text('Inicia sesión para ver tu panel.'));
    }

    return StreamBuilder<List<TutorOffering>>(
      stream: offeringsStream,
      builder: (context, offeringsSnapshot) {
        if (offeringsSnapshot.hasError) {
          return _DashboardMessage(
            message: AuthService.messageFor(offeringsSnapshot.error!),
          );
        }
        if (!offeringsSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final offerings = offeringsSnapshot.data!;
        final pendingCount = requests
            .where((request) => request.status == 'pending')
            .length;
        final upcoming = requests
            .where(
              (request) =>
                  request.status == 'confirmed' &&
                  request.startsAt.isAfter(DateTime.now()),
            )
            .take(3)
            .toList();

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
          children: [
            Text('Panel de tutor', style: AppTextStyles.tituloPagina),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'Consulta tus materias y las solicitudes de tus tutorados.',
              style: AppTextStyles.cuerpoSecundario,
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    icon: Icons.menu_book_outlined,
                    title: 'Materias activas',
                    value: offerings.where((item) => item.active).length,
                    onTap: onViewSubjects,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _SummaryCard(
                    icon: Icons.mark_email_unread_outlined,
                    title: 'Solicitudes pendientes',
                    value: pendingCount,
                    onTap: onViewRequests,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: onViewRequests,
              icon: const Icon(Icons.people_alt_outlined),
              label: const Text('Ver solicitudes de tutorados'),
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              onPressed: onViewSubjects,
              icon: const Icon(Icons.edit_note_outlined),
              label: const Text('Administrar mis materias'),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text('Próximas tutorías', style: AppTextStyles.tituloSeccion),
            const SizedBox(height: AppSpacing.sm),
            if (upcoming.isEmpty)
              const _DashboardMessage(
                message: 'Aún no tienes tutorías confirmadas próximas.',
              )
            else
              ...upcoming.map(_UpcomingRequestCard.new),
          ],
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final int value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppColors.primario),
              const SizedBox(height: AppSpacing.sm),
              Text('$value', style: AppTextStyles.tituloPagina),
              Text(title, style: AppTextStyles.cuerpoSecundario),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpcomingRequestCard extends StatelessWidget {
  const _UpcomingRequestCard(this.request);

  final TutoringRequest request;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: AppColors.primarioSuave,
          child: Icon(Icons.person_outline, color: AppColors.primario),
        ),
        title: Text(request.subject),
        subtitle: Text(
          '${request.studentName} · ${_formatDateTime(request.startsAt)}',
        ),
        isThreeLine: false,
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final date = '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    final hour =
        '${dateTime.hour.toString().padLeft(2, '0')}:'
        '${dateTime.minute.toString().padLeft(2, '0')}';
    return '$date · $hour';
  }
}

class _DashboardMessage extends StatelessWidget {
  const _DashboardMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: AppTextStyles.cuerpoSecundario,
        ),
      ),
    );
  }
}
