import 'package:flutter/material.dart';

import '../../core/core_theme.dart';
import '../../models/tutor_offering.dart';
import '../../services/auth_service.dart';
import '../../services/tutoring_service.dart';

class TutorOfferingsScreen extends StatefulWidget {
  const TutorOfferingsScreen({super.key});

  @override
  State<TutorOfferingsScreen> createState() => _TutorOfferingsScreenState();
}

class _TutorOfferingsScreenState extends State<TutorOfferingsScreen> {
  final TutoringService _service = TutoringService();

  Future<void> _openEditor({
    TutorOffering? offering,
    bool reactivate = false,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.transparente,
      builder: (context) => _OfferingEditor(
        service: _service,
        offering: offering,
        reactivate: reactivate,
      ),
    );
  }

  Future<void> _deactivate(TutorOffering offering) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Desactivar materia'),
        content: Text(
          '“${offering.subject}” dejará de aparecer en la búsqueda de alumnos. '
          'Las tutorías ya solicitadas no se borrarán.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Volver'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Desactivar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _service.deactivateOffering(offering.id);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(AuthService.messageFor(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    if (user == null) {
      return const Center(child: Text('Inicia sesión para ver tus materias.'));
    }

    return Scaffold(
      backgroundColor: AppColors.fondo,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('Agregar materia'),
      ),
      body: StreamBuilder<List<TutorOffering>>(
        stream: _service.watchTutorOfferings(user.uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _OfferingMessage(
              message: AuthService.messageFor(snapshot.error!),
              icon: Icons.cloud_off_outlined,
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final offerings = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 96),
            children: [
              const Text(
                'Mis materias',
                style: TextStyle(
                  color: AppColors.textoPrincipal,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Publica lo que enseñas, tu precio por hora y los horarios '
                'en que puedes dar tutoría.',
                style: TextStyle(color: AppColors.textoSecundario, height: 1.4),
              ),
              const SizedBox(height: 18),
              if (offerings.isEmpty)
                const _OfferingMessage(
                  message: 'Aún no has agregado materias.',
                  icon: Icons.menu_book_outlined,
                )
              else
                ...offerings.map(
                  (offering) => _OfferingCard(
                    offering: offering,
                    onEdit: () => _openEditor(offering: offering),
                    onToggle: () => offering.active
                        ? _deactivate(offering)
                        : _openEditor(offering: offering, reactivate: true),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _OfferingEditor extends StatefulWidget {
  const _OfferingEditor({
    required this.service,
    required this.reactivate,
    this.offering,
  });

  final TutoringService service;
  final TutorOffering? offering;
  final bool reactivate;

  @override
  State<_OfferingEditor> createState() => _OfferingEditorState();
}

class _OfferingEditorState extends State<_OfferingEditor> {
  static const _days = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _subjectController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final Set<int> _selectedDays;
  late TimeOfDay _start;
  late TimeOfDay _end;
  String _modality = 'Presencial';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final offering = widget.offering;
    _subjectController = TextEditingController(text: offering?.subject ?? '');
    _descriptionController = TextEditingController(
      text: offering?.description ?? '',
    );
    _priceController = TextEditingController(
      text: offering?.hourlyPrice == null
          ? ''
          : offering!.hourlyPrice.toStringAsFixed(0),
    );
    _selectedDays = offering == null
        ? {}
        : offering.availability.map((window) => window.weekday).toSet();
    _modality = offering?.modality ?? 'Presencial';
    final firstWindow = offering?.availability.firstOrNull;
    _start = _timeFromMinute(firstWindow?.startMinute ?? 9 * 60);
    _end = _timeFromMinute(firstWindow?.endMinute ?? 17 * 60);
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  static TimeOfDay _timeFromMinute(int minute) =>
      TimeOfDay(hour: minute ~/ 60, minute: minute % 60);

  static int _minuteFromTime(TimeOfDay time) => time.hour * 60 + time.minute;

  Future<void> _chooseTime({required bool start}) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: start ? _start : _end,
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (start) {
        _start = selected;
      } else {
        _end = selected;
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedDays.isEmpty) {
      _showError('Selecciona al menos un día disponible.');
      return;
    }
    if (_minuteFromTime(_end) - _minuteFromTime(_start) <
        tutoringSessionDurationMinutes) {
      _showError('El horario debe tener al menos una hora de duración.');
      return;
    }

    setState(() => _saving = true);
    try {
      final availability =
          _selectedDays
              .map(
                (weekday) => WeeklyAvailability(
                  weekday: weekday,
                  startMinute: _minuteFromTime(_start),
                  endMinute: _minuteFromTime(_end),
                ),
              )
              .toList()
            ..sort((a, b) => a.weekday.compareTo(b.weekday));

      await widget.service.saveOffering(
        id: widget.offering?.id,
        subject: _subjectController.text,
        description: _descriptionController.text,
        hourlyPrice: double.parse(_priceController.text.trim()),
        modality: _modality,
        availability: availability,
        active: widget.reactivate || (widget.offering?.active ?? true),
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      _showError(_friendlyError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _friendlyError(Object error) {
    if (error is ArgumentError) {
      return error.message?.toString() ?? 'Revisa los datos ingresados.';
    }
    if (error is StateError) return error.message;
    return AuthService.messageFor(error);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      decoration: const BoxDecoration(
        color: AppColors.superficie,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Form(
        key: _formKey,
        child: ListView(
          shrinkWrap: true,
          children: [
            Text(
              widget.offering == null ? 'Agregar materia' : 'Editar materia',
              style: const TextStyle(
                color: AppColors.textoPrincipal,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _subjectController,
              maxLength: 80,
              decoration: const InputDecoration(
                labelText: 'Materia',
                hintText: 'Ej. Álgebra lineal',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Escribe la materia.'
                  : null,
            ),
            TextFormField(
              controller: _descriptionController,
              maxLength: 500,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Descripción (opcional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _priceController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Cobro por hora',
                prefixText: '\$ ',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final price = double.tryParse(value?.trim() ?? '');
                return price == null || !price.isFinite || price <= 0
                    ? 'Ingresa un precio válido.'
                    : null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _modality,
              decoration: const InputDecoration(
                labelText: 'Modalidad',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'Presencial',
                  child: Text('Presencial'),
                ),
                DropdownMenuItem(value: 'En línea', child: Text('En línea')),
                DropdownMenuItem(value: 'Ambas', child: Text('Ambas')),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _modality = value);
              },
            ),
            const SizedBox(height: 18),
            const Text(
              'Días disponibles',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            Wrap(
              spacing: 5,
              children: List.generate(_days.length, (index) {
                final weekday = index + 1;
                return FilterChip(
                  label: Text(_days[index]),
                  selected: _selectedDays.contains(weekday),
                  onSelected: (selected) => setState(() {
                    if (selected) {
                      _selectedDays.add(weekday);
                    } else {
                      _selectedDays.remove(weekday);
                    }
                  }),
                );
              }),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _chooseTime(start: true),
                    icon: const Icon(Icons.schedule),
                    label: Text('Desde ${_start.format(context)}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _chooseTime(start: false),
                    icon: const Icon(Icons.schedule),
                    label: Text('Hasta ${_end.format(context)}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      widget.offering == null
                          ? 'Publicar materia'
                          : 'Guardar cambios',
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfferingCard extends StatelessWidget {
  const _OfferingCard({
    required this.offering,
    required this.onEdit,
    required this.onToggle,
  });

  final TutorOffering offering;
  final VoidCallback onEdit;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final days = offering.availability
        .map(
          (window) => const [
            'Lun',
            'Mar',
            'Mié',
            'Jue',
            'Vie',
            'Sáb',
            'Dom',
          ][window.weekday - 1],
        )
        .join(', ');
    final firstWindow = offering.availability.firstOrNull;
    final timeRange = firstWindow == null
        ? 'Sin horario'
        : '${_formatMinute(firstWindow.startMinute)}–'
              '${_formatMinute(firstWindow.endMinute)}';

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
                Expanded(
                  child: Text(
                    offering.subject,
                    style: const TextStyle(
                      color: AppColors.textoPrincipal,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  offering.active ? 'Activa' : 'Pausada',
                  style: TextStyle(
                    color: offering.active
                        ? AppColors.exito
                        : AppColors.textoSecundario,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '\$${offering.hourlyPrice.toStringAsFixed(2)} / hora · '
              '${offering.modality}',
              style: AppTextStyles.cuerpoMedio,
            ),
            if (offering.description.isNotEmpty) ...[
              const SizedBox(height: 7),
              Text(
                offering.description,
                style: AppTextStyles.cuerpoSecundario,
              ),
            ],
            const SizedBox(height: 9),
            Row(
              children: [
                const Icon(Icons.calendar_today, size: 15),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    '$days · $timeRange',
                    style: AppTextStyles.cuerpoMedio,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Editar'),
                ),
                TextButton.icon(
                  onPressed: onToggle,
                  icon: Icon(
                    offering.active
                        ? Icons.pause_circle_outline
                        : Icons.play_arrow,
                  ),
                  label: Text(offering.active ? 'Desactivar' : 'Reactivar'),
                  style: TextButton.styleFrom(
                    foregroundColor: offering.active
                        ? AppColors.error
                        : AppColors.exito,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _formatMinute(int minute) {
    final hour = minute ~/ 60;
    final remainder = minute % 60;
    return '${hour.toString().padLeft(2, '0')}:'
        '${remainder.toString().padLeft(2, '0')}';
  }
}

class _OfferingMessage extends StatelessWidget {
  const _OfferingMessage({required this.message, required this.icon});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
