import 'package:flutter/material.dart';

import '../../core/core_theme.dart';
import '../../models/tutoring_cart_item.dart';

class StudentTutoringCartScreen extends StatelessWidget {
  const StudentTutoringCartScreen({
    required this.items,
    required this.submitting,
    required this.onRemove,
    required this.onSubmit,
    super.key,
  });

  final List<TutoringCartItem> items;
  final bool submitting;
  final ValueChanged<String> onRemove;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final total = items.fold<double>(0, (sum, item) => sum + item.price);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      children: [
        const Text(
          'Mi carrito',
          style: TextStyle(
            color: AppColors.textoPrincipal,
            fontSize: 27,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Revisa tus horarios y el total estimado antes de solicitar.',
          style: TextStyle(color: AppColors.textoSecundario, height: 1.4),
        ),
        const SizedBox(height: 18),
        if (items.isEmpty)
          const _CartMessage(
            icon: Icons.shopping_cart_outlined,
            message: 'Tu carrito está vacío. Agrega tutorías desde Buscar.',
          )
        else ...[
          ...items.map(
            (item) => _CartItemCard(
              item: item,
              submitting: submitting,
              onRemove: () => onRemove(item.id),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            color: AppColors.primarioSuave,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Total estimado',
                          style: TextStyle(
                            color: AppColors.textoPrincipal,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        '\$${total.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: AppColors.primario,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${items.length} ${items.length == 1 ? 'hora' : 'horas'} '
                    'de tutoría. No se realizará ningún cobro.',
                    style: AppTextStyles.cuerpoSecundario,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: submitting ? null : onSubmit,
            icon: submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send_outlined),
            label: Text(
              submitting ? 'Enviando solicitudes...' : 'Solicitar tutorías',
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Cada tutoría se enviará como una solicitud independiente. '
            'El carrito no procesa pagos; para registrar solicitudes en '
            'Firebase se requieren Cloud Functions activas.',
            textAlign: TextAlign.center,
            style: AppTextStyles.cuerpoSecundario,
          ),
        ],
      ],
    );
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.item,
    required this.submitting,
    required this.onRemove,
  });

  final TutoringCartItem item;
  final bool submitting;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final date = item.startsAt;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: AppColors.superficie,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CircleAvatar(
              backgroundColor: AppColors.primarioSuave,
              child: Icon(Icons.menu_book_outlined, color: AppColors.primario),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.offering.subject,
                    style: const TextStyle(
                      color: AppColors.textoPrincipal,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Tutor: ${item.offering.tutorName}',
                    style: AppTextStyles.cuerpoSecundario,
                  ),
                  Text(
                    '${_formatDate(date)} · ${_formatTime(date)} · '
                    '${item.offering.modality}',
                    style: AppTextStyles.cuerpoSecundario,
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '\$${item.price.toStringAsFixed(2)} / hora',
                    style: const TextStyle(
                      color: AppColors.textoPrincipal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Quitar del carrito',
              onPressed: submitting ? null : onRemove,
              icon: const Icon(Icons.delete_outline, color: AppColors.error),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartMessage extends StatelessWidget {
  const _CartMessage({required this.icon, required this.message});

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
