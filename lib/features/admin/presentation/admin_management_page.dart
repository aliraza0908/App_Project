import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/theme.dart';
import '../../../shared/widgets/pieces.dart';
import '../domain/admin_management.dart';
import 'admin_log.dart';

/// Super-admin screen: add/remove admins by email, set role and
/// permissions, revoke pending invites. config/admins is the source
/// of truth; firestore.rules only lets super admins write it, and
/// the last super admin cannot be removed (checked here and in
/// AdminManagement.removalBlocker). Every change is audit-logged.
class AdminManagementPage extends StatefulWidget {
  const AdminManagementPage({super.key});
  @override
  State<AdminManagementPage> createState() => _AdminManagementPageState();
}

class _AdminManagementPageState extends State<AdminManagementPage> {
  final _email = TextEditingController();
  String _level = 'admin';
  final Set<String> _perms = {...AdminManagement.defaultPermissions};
  bool _busy = false;

  DocumentReference<Map<String, dynamic>> get _config =>
      FirebaseFirestore.instance.collection('config').doc('admins');
  String get _me => FirebaseAuth.instance.currentUser?.email ?? '';

  List<String> _list(Map<String, dynamic> d, String key) => [
    for (final e in (d[key] as List? ?? const [])) e.toString(),
  ];

  Future<void> _save(
    Map<String, dynamic> data,
    String action,
    String target,
    String ok,
  ) async {
    setState(() => _busy = true);
    try {
      await _config.set(data, SetOptions(merge: true));
      await AdminLog.record(
        action: action,
        targetType: 'admin',
        details: target,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ok)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not save. Only a super admin can manage admins.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _config.snapshots(),
      builder: (context, snap) {
        final data = snap.data?.data() ?? <String, dynamic>{};
        final emails = _list(data, 'emails');
        final supers = _list(data, 'superEmails');
        final permsRaw = (data['permissions'] as Map?) ?? const {};
        final invites = (data['invites'] as Map?) ?? const {};
        final iAmSuper = AdminManagement.isSuper(_me, supers);
        return TPage(
          title: 'Admins',
          subtitle:
              'Only super admins can add or remove admins. '
              'The last super admin cannot be removed.',
          tag: 'ADMIN / ADMINS',
          children: [
            if (!iAmSuper)
              const TCard(
                child: Text(
                  'You are an admin, not a super admin, so you can view '
                  'this list but cannot change it.',
                ),
              ),
            for (final email in emails)
              TCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    AdminManagement.isSuper(email, supers)
                        ? Icons.workspace_premium_outlined
                        : Icons.shield_outlined,
                    color: Pal.tealDeep,
                  ),
                  title: Text(
                    email,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    AdminManagement.isSuper(email, supers)
                        ? 'Super admin · all permissions'
                        : 'Admin · ${[for (final p in (permsRaw[email] as List? ?? AdminManagement.defaultPermissions)) AdminManagement.labels[p] ?? p].join(', ')}',
                  ),
                  trailing: iAmSuper
                      ? IconButton(
                          tooltip: 'Remove admin',
                          icon: const Icon(Icons.person_remove_outlined),
                          onPressed: _busy
                              ? null
                              : () async {
                                  final blocker =
                                      AdminManagement.removalBlocker(
                                        actorEmail: _me,
                                        targetEmail: email,
                                        superEmails: supers,
                                      );
                                  if (blocker != null) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(blocker)),
                                    );
                                    return;
                                  }
                                  final nextPerms = {...permsRaw}
                                    ..remove(email);
                                  await _save(
                                    {
                                      'emails': emails
                                          .where((e) => e != email)
                                          .toList(),
                                      'superEmails': supers
                                          .where((e) => e != email)
                                          .toList(),
                                      'permissions': nextPerms,
                                    },
                                    'admin_revoked',
                                    email,
                                    'Admin access removed.',
                                  );
                                },
                        )
                      : null,
                ),
              ),
            if (invites.isNotEmpty) ...[
              sectionHeader('Pending invites'),
              for (final entry in invites.entries)
                TCard(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(entry.key.toString()),
                    subtitle: Text(
                      'Invited as ${(entry.value as Map?)?['level'] ?? 'admin'} — access starts when they sign up with this email.',
                    ),
                    trailing: iAmSuper
                        ? TextButton(
                            onPressed: _busy
                                ? null
                                : () => _save(
                                    {
                                      'invites': {...invites}
                                        ..remove(entry.key),
                                    },
                                    'admin_invite_revoked',
                                    entry.key.toString(),
                                    'Invite revoked.',
                                  ),
                            child: const Text('Revoke'),
                          )
                        : null,
                  ),
                ),
            ],
            if (iAmSuper) ...[
              sectionHeader('Add an admin'),
              TCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email address',
                        hintText: 'person@example.com',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: _level,
                      decoration: const InputDecoration(labelText: 'Role'),
                      items: const [
                        DropdownMenuItem(value: 'admin', child: Text('Admin')),
                        DropdownMenuItem(
                          value: 'super',
                          child: Text('Super admin'),
                        ),
                      ],
                      onChanged: (v) => setState(() => _level = v ?? 'admin'),
                    ),
                    if (_level == 'admin') ...[
                      const SizedBox(height: 12),
                      const Text(
                        'Permissions',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      for (final p in AdminManagement.permissions)
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          title: Text(AdminManagement.labels[p] ?? p),
                          value: _perms.contains(p),
                          onChanged: (v) => setState(
                            () => v == true ? _perms.add(p) : _perms.remove(p),
                          ),
                        ),
                    ],
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _busy
                          ? null
                          : () async {
                              final email = AdminManagement.norm(_email.text);
                              if (!email.contains('@')) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Enter a valid email address.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              final nextEmails = {...emails, email}.toList();
                              final nextSupers = _level == 'super'
                                  ? {...supers, email}.toList()
                                  : supers.where((e) => e != email).toList();
                              await _save(
                                {
                                  'emails': nextEmails,
                                  'superEmails': nextSupers,
                                  'permissions': {
                                    ...permsRaw,
                                    email: _level == 'super'
                                        ? AdminManagement.permissions
                                        : AdminManagement.cleanPermissions(
                                            _perms,
                                          ),
                                  },
                                  'invites': {
                                    ...invites,
                                    email: {'level': _level},
                                  },
                                },
                                'admin_granted',
                                email,
                                'Admin added. If they have no account yet, access starts when they sign up with this email.',
                              );
                              _email.clear();
                            },
                      child: const Text('Add admin'),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
