import 'package:flutter_test/flutter_test.dart';
import 'package:talaash_app/features/admin/domain/admin_management.dart';

void main() {
  test('super admin holds every permission', () {
    expect(
      AdminManagement.hasPermission(
        'ali@x.com',
        ['ali@x.com'],
        {},
        'data_export',
      ),
      isTrue,
    );
  });
  test('regular admin defaults exclude data export', () {
    expect(
      AdminManagement.hasPermission('a@x.com', ['ali@x.com'], {}, 'escrow'),
      isTrue,
    );
    expect(
      AdminManagement.hasPermission(
        'a@x.com',
        ['ali@x.com'],
        {},
        'data_export',
      ),
      isFalse,
    );
  });
  test('last super admin cannot be removed', () {
    expect(
      AdminManagement.removalBlocker(
        actorEmail: 'ali@x.com',
        targetEmail: 'ali@x.com',
        superEmails: ['ali@x.com'],
      ),
      isNotNull,
    );
    expect(
      AdminManagement.removalBlocker(
        actorEmail: 'ali@x.com',
        targetEmail: 'b@x.com',
        superEmails: ['ali@x.com', 'b@x.com'],
      ),
      isNull,
    );
  });
  test('non-super cannot manage admins', () {
    expect(
      AdminManagement.removalBlocker(
        actorEmail: 'a@x.com',
        targetEmail: 'b@x.com',
        superEmails: ['ali@x.com'],
      ),
      isNotNull,
    );
  });
}
