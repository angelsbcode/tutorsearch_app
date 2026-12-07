import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tutorsearch_app/services/onboarding_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('onboarding is remembered after it is completed', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = OnboardingPreferences();

    expect(await preferences.hasCompleted(), isFalse);

    await preferences.markCompleted();

    expect(await preferences.hasCompleted(), isTrue);
  });
}
