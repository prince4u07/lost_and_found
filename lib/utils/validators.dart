String? validateEmail(String? value) {
  final email = value?.trim() ?? '';
  final separator = email.indexOf('@');
  if (separator <= 0 ||
      separator == email.length - 1 ||
      !email.substring(separator).contains('.')) {
    return 'Enter a valid email';
  }
  return null;
}

String? validatePassword(String? value) {
  return (value?.length ?? 0) < 6 ? 'Minimum 6 characters' : null;
}

String? validateRequired(String? value, String label) {
  return value == null || value.trim().isEmpty
      ? 'Enter ${label.toLowerCase()}'
      : null;
}
