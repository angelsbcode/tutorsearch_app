import 'package:flutter/material.dart';

import '../core/core_theme.dart';
import '../services/auth_service.dart';
import 'admin/admin_dashboard_screen.dart';
import 'catalog_screen.dart';
import 'student/student_tutor_search_screen.dart';
import 'tutor/tutor_home_screen.dart';
import 'role_mode_selection_screen.dart';

Widget homeForRole(String? role) {
  switch (role?.trim().toLowerCase()) {
    case 'admin':
      return const AdminDashboardScreen();
    case 'alumno':
      return const StudentTutorSearchScreen();
    case 'tutor':
      return const TutorHomeScreen();
    case 'ambos':
      return const RoleModeSelectionScreen();
    default:
      return const TutorCatalogScreen();
  }
}

class AuthenticatedHomeScreen extends StatefulWidget {
  const AuthenticatedHomeScreen({super.key});

  @override
  State<AuthenticatedHomeScreen> createState() =>
      _AuthenticatedHomeScreenState();
}

class _AuthenticatedHomeScreenState extends State<AuthenticatedHomeScreen> {
  late Future<String?> _roleFuture;

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  void _loadRole() {
    _roleFuture = AuthService().getCurrentRole();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _roleFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_outlined,
                      size: 48,
                      color: AppColors.primario,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      AuthService.messageFor(snapshot.error!),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => setState(_loadRole),
                      child: const Text('Intentar de nuevo'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (!snapshot.hasData &&
            snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return homeForRole(snapshot.data);
      },
    );
  }
}
