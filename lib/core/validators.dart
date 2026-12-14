import '../features/gigs/domain/entities/gig.dart';

/// Validation rules for the gig form (used by both Create and Edit).
class GigValidators {
  static String? title(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Title is required';
    if (v.length < 5) return 'Title must be at least 5 characters';
    if (v.length > 60) return 'Title cannot be longer than 60 characters';
    return null;
  }

  static String? category(String? value) =>
      value == null || !gigCategories.contains(value) ? 'Please select a category' : null;

  static String? price(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Price is required';
    final n = int.tryParse(v);
    if (n == null) return 'Price must contain numbers only';
    if (n < 500) return 'Price must be at least PKR 500';
    if (n > 500000) return 'Price cannot be more than PKR 500,000';
    return null;
  }

  static String? deliveryDays(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Delivery time is required';
    final n = int.tryParse(v);
    if (n == null) return 'Delivery time must contain numbers only';
    if (n < 1 || n > 60) return 'Delivery time must be between 1 and 60 days';
    return null;
  }

  static String? description(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Description is required';
    if (v.length < 20) return 'Description must be at least 20 characters';
    if (v.length > 500) return 'Description cannot be longer than 500 characters';
    return null;
  }

  static String? email(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Contact email is required';
    if (v.length > 100) return 'Email is too long';
    final ok = RegExp(r'^[\w.+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$').hasMatch(v);
    return ok ? null : 'Enter a valid email address (e.g. name@example.com)';
  }
}
