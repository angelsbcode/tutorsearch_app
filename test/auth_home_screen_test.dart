import 'package:flutter_test/flutter_test.dart';
import 'package:tutorsearch_app/features/admin_dashboard_screen.dart';
import 'package:tutorsearch_app/features/auth_home_screen.dart';
import 'package:tutorsearch_app/features/role_mode_selection_screen.dart';
import 'package:tutorsearch_app/features/student_tutor_search_screen.dart';
import 'package:tutorsearch_app/features/tutor_home_screen.dart';

void main() {
  group('homeForRole', () {
    test('routes learners to tutor search', () {
      expect(homeForRole('alumno'), isA<StudentTutorSearchScreen>());
    });

    test('routes tutors to the tutor workspace', () {
      expect(homeForRole('tutor'), isA<TutorHomeScreen>());
    });

    test('routes combined accounts to the mode selector', () {
      expect(homeForRole('ambos'), isA<RoleModeSelectionScreen>());
    });

    test('routes administrators to protected account management', () {
      expect(homeForRole('admin'), isA<AdminDashboardScreen>());
    });
  });
}
