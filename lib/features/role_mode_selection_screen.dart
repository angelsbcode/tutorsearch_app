import 'package:flutter/material.dart';

import '../core/core_theme.dart';
import '../core/widgets/account_header.dart';
import '../services/auth_service.dart';
import 'shared/edit_profile_screen.dart';
import 'auth/login_screen.dart';
import 'student/student_tutor_search_screen.dart';
import 'tutor/tutor_home_screen.dart';

class RoleModeSelectionScreen extends StatefulWidget {
  const RoleModeSelectionScreen({super.key});

  @override
  State<RoleModeSelectionScreen> createState() =>
      _RoleModeSelectionScreenState();
}

class _RoleModeSelectionScreenState extends State<RoleModeSelectionScreen> {
  bool _signingOut = false;

  void _openMode(BuildContext context, Widget screen) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => screen),
      (_) => false,
    );
  }

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    try {
      await AuthService().signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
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
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const EditProfileScreen()));
    if (mounted) setState(() {});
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
              ),
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(
                          Icons.swap_horiz_rounded,
                          color: AppColors.primario,
                          size: 48,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          '¿Cómo quieres usar TutorUP?',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Elige un espacio de trabajo. Tus herramientas de tutor '
                          'y de tutorado se mostrarán por separado.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        _ModeCard(
                          icon: Icons.search_rounded,
                          title: 'Buscar tutorías',
                          description:
                              'Explora tutores, solicita sesiones y revisa tus '
                              'tutorías como alumno.',
                          onTap: () => _openMode(
                            context,
                            const StudentTutorSearchScreen(
                              allowModeSwitch: true,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _ModeCard(
                          icon: Icons.school_outlined,
                          title: 'Ofrecer tutorías',
                          description:
                              'Administra tus materias, disponibilidad, '
                              'solicitudes y agenda como tutor.',
                          onTap: () => _openMode(
                            context,
                            const TutorHomeScreen(allowModeSwitch: true),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.primarioSuave,
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: Icon(icon, color: AppColors.primario, size: 28),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.tituloTarjeta),
                    const SizedBox(height: AppSpacing.xs),
                    Text(description, style: AppTextStyles.cuerpoSecundario),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const Icon(Icons.arrow_forward_ios, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}
