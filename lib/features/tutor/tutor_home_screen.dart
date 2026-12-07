import 'package:flutter/material.dart';

import '../../core/core_theme.dart';
import '../../core/widgets/account_header.dart';
import '../../models/tutor_model.dart';
import '../../repositories/tutor_repository.dart';
import '../../services/auth_service.dart';
import '../shared/edit_profile_screen.dart';
import '../auth/login_screen.dart';
import '../student/student_tutor_offerings_screen.dart';
import '../../models/tutor_offering.dart';
import '../../models/tutoring_request.dart';
import '../../services/tutoring_service.dart';
import '../role_mode_selection_screen.dart';
import 'tutor_agenda_screen.dart';
import 'tutor_offerings_screen.dart';
import '/features/tutor_dashboard_screen.dart';
  
class TutorHomeScreen extends StatefulWidget {
  const TutorHomeScreen({super.key, this.allowModeSwitch = false});

  final bool allowModeSwitch;

  @override
  State<TutorHomeScreen> createState() => _TutorHomeScreenState();
}

class _TutorHomeScreenState extends State<TutorHomeScreen> {
  int _selectedTab = 0;
  bool _signingOut = false;
  final TutoringService _tutoringService = TutoringService();
  Stream<List<TutoringRequest>>? _tutorRequestsStream;
  Stream<List<TutorOffering>>? _tutorOfferingsStream;

  @override
  void initState() {
    super.initState();
    final userUid = AuthService().currentUser?.uid;
    if (userUid != null) {
      _tutorRequestsStream = _tutoringService.watchTutorRequests(userUid);
      _tutorOfferingsStream = _tutoringService.watchTutorOfferings(userUid);
    }
  }

  Future<void> _editProfile() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const EditProfileScreen()));
    if (mounted) setState(() {});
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
              child: _tutorRequestsStream == null
                  ? const Center(
                      child: Text(
                        'Inicia sesión para ver tu espacio de tutor.',
                      ),
                    )
                  : StreamBuilder<List<TutoringRequest>>(
                      stream: _tutorRequestsStream,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              child: Text(
                                AuthService.messageFor(snapshot.error!),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          );
                        }
                        if (!snapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }

                        final requests = snapshot.data!;
                        return IndexedStack(
                          index: _selectedTab,
                          children: [
                            TutorDashboardScreen(
                              requests: requests,
                              offeringsStream: _tutorOfferingsStream!,
                              onViewSubjects: () =>
                                  setState(() => _selectedTab = 1),
                              onViewRequests: () =>
                                  setState(() => _selectedTab = 2),
                            ),
                            const TutorOfferingsScreen(),
                            TutorAgendaScreen(
                              requests: requests,
                              showCalendar: false,
                            ),
                            TutorAgendaScreen(requests: requests),
                            _TutorProfile(onEditProfile: _editProfile),
                          ],
                        );
                      },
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
          NavigationDestination(
            icon: Icon(Icons.people_alt_outlined),
            selectedIcon: Icon(Icons.people_alt),
            label: 'Solicitudes',
          ),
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
