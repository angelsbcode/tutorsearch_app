import 'package:flutter_test/flutter_test.dart';
import 'package:tutorsearch_app/features/admin/admin_dashboard_screen.dart';
import 'package:tutorsearch_app/features/auth_home_screen.dart';
import 'package:tutorsearch_app/features/student/student_tutor_search_screen.dart';
import 'package:tutorsearch_app/features/tutor/tutor_home_screen.dart';

void main() {
  group('homeForRole', () {
    test('routes learners to tutor search', () {
      expect(homeForRole('alumno'), isA<StudentTutorSearchScreen>());
    });

    test('routes tutors and combined accounts to the tutor workspace', () {
      expect(homeForRole('tutor'), isA<TutorHomeScreen>());
      expect(homeForRole('ambos'), isA<TutorHomeScreen>());
    });

    test('routes administrators to protected account management', () {
      expect(homeForRole('admin'), isA<AdminDashboardScreen>());
    });
  });
}
