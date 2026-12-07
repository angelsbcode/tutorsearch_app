import 'package:flutter/material.dart';

import '../../core/core_theme.dart';
import '../../models/tutor_offering.dart';
import '../../services/auth_service.dart';
import '../../services/tutoring_service.dart';
import 'tutor_reviews_screen.dart';

class StudentTutorOfferingsScreen extends StatefulWidget {
  const StudentTutorOfferingsScreen({super.key});

  @override
  State<StudentTutorOfferingsScreen> createState() =>
      _StudentTutorOfferingsScreenState();
}

class _StudentTutorOfferingsScreenState
    extends State<StudentTutorOfferingsScreen> {
  final TutoringService _service = TutoringService();
  String _query = '';

  Future<void> _request(TutorOffering offering) async {
    final requested = await showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.transparente,
      builder: (context) => _TutoringRequestSheet(offering: offering),
    );
    if (requested == null || !mounted) return;

    try {
      await _service.requestTutoring(offering: offering, startsAt: requested);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Solicitud enviada. Espera la respuesta del tutor.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(AuthService.messageFor(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      children: [
        const Text(
          'Buscar tutor',
          style: TextStyle(
            color: AppColors.textoPrincipal,
            fontSize: 27,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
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
        const SizedBox(height: 8),
        const Text(
          'Los horarios publicados corresponden a la hora local del tutor; '
          'al solicitar, verás las horas en tu zona.',
          style: TextStyle(color: AppColors.textoSecundario, fontSize: 12),
        ),
        const SizedBox(height: 18),
        StreamBuilder<List<TutorOffering>>(
          stream: _service.watchActiveOfferings(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _CatalogMessage(
                icon: Icons.cloud_off_outlined,
                message: AuthService.messageFor(snapshot.error!),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            return StreamBuilder<List<TutorOffering>>(
              stream: _service.watchDemoOfferings(),
              builder: (context, demoSnapshot) {
                if (demoSnapshot.hasError) {
                  return _CatalogMessage(
                    icon: Icons.cloud_off_outlined,
                    message: AuthService.messageFor(demoSnapshot.error!),
                  );
                }
                if (!demoSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return _buildOfferings([
                  ...snapshot.data!,
                  ...demoSnapshot.data!,
                ]);
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildOfferings(List<TutorOffering> allOfferings) {
    final query = _query.toLowerCase();
    final currentUid = AuthService().currentUser?.uid;
    final offerings = allOfferings.where((offering) {
      return offering.tutorUid != currentUid &&
          (offering.subject.toLowerCase().contains(query) ||
              offering.tutorName.toLowerCase().contains(query));
    }).toList();
    if (offerings.isEmpty) {
      return _CatalogMessage(
        icon: Icons.search_off,
        message: query.isEmpty
            ? 'Aún no hay materias publicadas.'
            : 'No encontramos tutorías que coincidan.',
      );
    }
    return Column(
      children: offerings
          .map(
            (offering) => _TutorOfferingCard(
              offering: offering,
              onRequest: () => _request(offering),
              onViewReviews: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => TutorReviewsScreen(
                    tutorUid: offering.tutorUid,
                    tutorName: offering.tutorName,
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _TutorOfferingCard extends StatelessWidget {
  const _TutorOfferingCard({
    required this.offering,
    required this.onRequest,
    required this.onViewReviews,
  });

  final TutorOffering offering;
  final VoidCallback onRequest;
  final VoidCallback onViewReviews;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: AppColors.superficie,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.exito,
                  backgroundImage: offering.demoImageAsset == null
                      ? null
                      : AssetImage(offering.demoImageAsset!),
                  child: offering.demoImageAsset == null
                      ? Text(
                          offering.tutorName
                              .split(' ')
                              .where((word) => word.isNotEmpty)
                              .take(2)
                              .map((word) => word[0])
                              .join()
                              .toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.superficie,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        offering.tutorName,
                        style: const TextStyle(
                          color: AppColors.textoPrincipal,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        offering.subject,
                        style: AppTextStyles.cuerpoSecundario,
                      ),
                      if (offering.isDemo)
                        const Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: _OfferingPill('Demostración'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (offering.description.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                offering.description,
                style: const TextStyle(
                  color: AppColors.textoMedio,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                _OfferingPill(offering.modality),
                if (offering.isDemo) ...[
                  if (offering.demoDaysAvailable.isNotEmpty)
                    _OfferingPill(
                      'Días: ${offering.demoDaysAvailable.join(', ')}',
                    ),
                  if (offering.demoTimeRanges.isNotEmpty)
                    _OfferingPill(
                      'Horario: ${offering.demoTimeRanges.join(', ')}',
                    ),
                ] else if (offering.availability.isEmpty)
                  const _OfferingPill('Horario por confirmar')
                else
                  ...offering.availability.map(
                    (window) => _OfferingPill(
                      '${_dayName(window.weekday)} · '
                      '${_formatMinute(window.startMinute)}–'
                      '${_formatMinute(window.endMinute)}',
                    ),
                  ),
                if (offering.demoRating != null)
                  _OfferingPill(
                    '${offering.demoRating!.toStringAsFixed(1)}'
                    ' · ${offering.demoReviewCount ?? 0} reseñas',
                  ),
              ],
            ),
            if (!offering.isDemo) ...[
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: onViewReviews,
                  icon: const Icon(Icons.star_outline),
                  label: const Text('Ver calificaciones y reseñas'),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '\$${offering.hourlyPrice.toStringAsFixed(2)} / hora',
                    style: const TextStyle(
                      color: AppColors.textoPrincipal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (offering.bookable)
                  FilledButton(
                    onPressed: onRequest,
                    child: const Text('Solicitar tutoría'),
                  )
                else
                  const _OfferingPill('No agendable'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _dayName(int weekday) =>
      const ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'][weekday - 1];

  static String _formatMinute(int minute) {
    final hour = minute ~/ 60;
    final remainder = minute % 60;
    return '${hour.toString().padLeft(2, '0')}:'
        '${remainder.toString().padLeft(2, '0')}';
  }
}

class _TutoringRequestSheet extends StatefulWidget {
  const _TutoringRequestSheet({required this.offering});

  final TutorOffering offering;

  @override
  State<_TutoringRequestSheet> createState() => _TutoringRequestSheetState();
}

class _TutoringRequestSheetState extends State<_TutoringRequestSheet> {
  DateTime? _date;
  DateTime? _start;

  bool _isSelectable(DateTime date) {
    final today = DateUtils.dateOnly(DateTime.now());
    if (date.isBefore(today)) return false;
    return widget.offering.startInstantsForLocalDate(date).isNotEmpty;
  }

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final firstDate = DateUtils.dateOnly(now);
    final lastDate = firstDate.add(const Duration(days: 180));
    final initialDate = _date != null && _isSelectable(_date!)
        ? _date
        : widget.offering.firstAvailableDate(from: firstDate);
    if (initialDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No hay horarios futuros disponibles para esta materia.',
          ),
        ),
      );
      return;
    }

    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      selectableDayPredicate: _isSelectable,
    );
    if (selected == null || !mounted) return;
    setState(() {
      _date = DateUtils.dateOnly(selected);
      _start = null;
    });
  }

  List<DateTime> get _availableStarts {
    final date = _date;
    if (date == null) return const [];
    return widget.offering.startInstantsForLocalDate(date);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      decoration: const BoxDecoration(
        color: AppColors.superficie,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Solicitar ${widget.offering.subject}',
            style: const TextStyle(
              color: AppColors.textoPrincipal,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${widget.offering.tutorName} · '
            '\$${widget.offering.hourlyPrice.toStringAsFixed(2)} por hora',
            style: AppTextStyles.cuerpoSecundario,
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _chooseDate,
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text(_date == null ? 'Elegir día' : _formatDate(_date!)),
          ),
          if (_date != null) ...[
            const SizedBox(height: 12),
            const Text(
              'Horarios disponibles',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            if (_availableStarts.isEmpty)
              const Text('No quedan horarios disponibles ese día.')
            else
              Wrap(
                spacing: 8,
                children: _availableStarts.map((start) {
                  final selected = _start == start;
                  return ChoiceChip(
                    label: Text(_formatTime(start)),
                    selected: selected,
                    onSelected: (_) => setState(() => _start = start),
                  );
                }).toList(),
              ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _start == null
                  ? null
                  : () => Navigator.pop(context, _start),
              child: const Text('Continuar con la solicitud'),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfferingPill extends StatelessWidget {
  const _OfferingPill(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primarioSuave,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        text,
        style: const TextStyle(color: AppColors.primario, fontSize: 11),
      ),
    );
  }
}

class _CatalogMessage extends StatelessWidget {
  const _CatalogMessage({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 38),
      child: Column(
        children: [
          Icon(icon, size: 44, color: AppColors.textoDeshabilitado),
          const SizedBox(height: 10),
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
    '${value.month.toString().padLeft(2, '0')}/'
    '${value.year}';

String _formatTime(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:'
    '${value.minute.toString().padLeft(2, '0')}';
