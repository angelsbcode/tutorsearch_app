import 'package:flutter/material.dart';

import '../../core/core_theme.dart';
import '../../models/tutor_review.dart';
import '../../services/auth_service.dart';
import '../../services/tutoring_service.dart';

class TutorReviewsScreen extends StatelessWidget {
  TutorReviewsScreen({
    required this.tutorUid,
    required this.tutorName,
    super.key,
  });

  final String tutorUid;
  final String tutorName;
  final TutoringService _service = TutoringService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Opiniones de $tutorName')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          StreamBuilder<TutorRatingSummary?>(
            stream: _service.watchTutorRating(tutorUid),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _ReviewMessage(
                  message: AuthService.messageFor(snapshot.error!),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final summary = snapshot.data;
              return _RatingSummaryCard(
                average: summary?.average ?? 0,
                count: summary?.count ?? 0,
              );
            },
          ),
          const SizedBox(height: 16),
          const Text(
            'Reseñas verificadas',
            style: TextStyle(
              color: AppColors.textoPrincipal,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          StreamBuilder<List<TutorReview>>(
            stream: _service.watchTutorReviews(tutorUid),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _ReviewMessage(
                  message: AuthService.messageFor(snapshot.error!),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.data!.isEmpty) {
                return const _ReviewMessage(
                  message: 'Este tutor aún no tiene reseñas.',
                );
              }
              return Column(
                children: snapshot.data!
                    .map((review) => _ReviewCard(review: review))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class SubmitTutorReviewScreen extends StatefulWidget {
  const SubmitTutorReviewScreen({
    required this.requestId,
    required this.tutorName,
    required this.subject,
    super.key,
  });

  final String requestId;
  final String tutorName;
  final String subject;

  @override
  State<SubmitTutorReviewScreen> createState() =>
      _SubmitTutorReviewScreenState();
}

class _SubmitTutorReviewScreenState extends State<SubmitTutorReviewScreen> {
  final TutoringService _service = TutoringService();
  final TextEditingController _commentController = TextEditingController();
  int _rating = 0;
  bool _saving = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona una calificación de 1 a 5.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await _service.submitTutorReview(
        requestId: widget.requestId,
        rating: _rating,
        comment: _commentController.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(AuthService.messageFor(error))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Evaluar tutor')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            widget.tutorName,
            style: const TextStyle(
              color: AppColors.textoPrincipal,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(widget.subject, style: AppTextStyles.cuerpoSecundario),
          const SizedBox(height: 24),
          const Text(
            '¿Cómo fue tu tutoría?',
            style: TextStyle(
              color: AppColors.textoPrincipal,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 4,
            children: List.generate(
              5,
              (index) => IconButton(
                tooltip: '${index + 1} estrellas',
                onPressed: _saving
                    ? null
                    : () => setState(() => _rating = index + 1),
                icon: Icon(
                  index < _rating ? Icons.star_rounded : Icons.star_outline,
                  color: AppColors.advertencia,
                  size: 34,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _commentController,
            minLines: 3,
            maxLines: 6,
            maxLength: 1000,
            enabled: !_saving,
            decoration: InputDecoration(
              labelText: 'Comentario (opcional)',
              hintText: 'Comparte cómo fue tu experiencia',
              filled: true,
              fillColor: AppColors.superficie,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.borde),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tu reseña es anónima: no mostraremos tu nombre ni tu correo. '
            'Solo aparecerá como alumno verificado.',
            style: AppTextStyles.cuerpoSecundario,
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Enviar reseña'),
          ),
        ],
      ),
    );
  }
}

class _RatingSummaryCard extends StatelessWidget {
  const _RatingSummaryCard({required this.average, required this.count});

  final double average;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.primarioSuave,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            const Icon(
              Icons.star_rounded,
              color: AppColors.advertencia,
              size: 34,
            ),
            const SizedBox(width: 10),
            Text(
              count == 0 ? 'Sin calificación' : average.toStringAsFixed(1),
              style: const TextStyle(
                color: AppColors.textoPrincipal,
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '$count ${count == 1 ? 'reseña' : 'reseñas'} verificadas',
                style: AppTextStyles.cuerpoSecundario,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});

  final TutorReview review;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: AppColors.superficie,
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Alumno verificado',
                    style: AppTextStyles.cuerpoMedio.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  _formatReviewDate(review.createdAt),
                  style: AppTextStyles.cuerpoSecundario,
                ),
              ],
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                ...List.generate(
                  5,
                  (index) => Icon(
                    index < review.rating
                        ? Icons.star_rounded
                        : Icons.star_outline,
                    color: AppColors.advertencia,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    review.subject,
                    style: AppTextStyles.cuerpoSecundario,
                  ),
                ),
              ],
            ),
            if (review.comment.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(review.comment, style: AppTextStyles.cuerpoMedio),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReviewMessage extends StatelessWidget {
  const _ReviewMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 22),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: AppTextStyles.cuerpoSecundario,
      ),
    );
  }
}

String _formatReviewDate(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/'
    '${value.month.toString().padLeft(2, '0')}/'
    '${value.year}';
