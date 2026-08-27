import 'package:flutter_test/flutter_test.dart';
import 'package:lost_and_found_app/utils/validators.dart';

void main() {
  test('email validator rejects malformed addresses', () {
    expect(validateEmail('student'), isNotNull);
    expect(validateEmail('student@college.edu'), isNull);
  });

  test('password validator requires at least six characters', () {
    expect(validatePassword('12345'), isNotNull);
    expect(validatePassword('123456'), isNull);
  });

  test('required validator rejects whitespace', () {
    expect(validateRequired('   ', 'Item name'), 'Enter item name');
    expect(validateRequired('Wallet', 'Item name'), isNull);
  });
}
