import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../domain/admin_export.dart';
import 'admin_log.dart';

/// Admin data center: one admin-only screen over the whole
/// platform — overview counts, searchable users with full admin
/// detail (email/phone/WhatsApp/institute/roll/verification) and
/// their applications, the unified applications list, opportunities,
/// CSV/JSON export (full or anonymized) and the audit log.
///
/// Data comes from direct Firestore reads (admin-only per
/// firestore.rules; users/posts/gigs/projects are signed-in read).
/// Lists are capped at [_limit] documents. Student-card URL/path is
/// never shown or exported here. Every open, user-detail view and
/// export is written to admin_logs via [AdminLog.record].
class AdminDataCenterPage extends StatefulWidget {
  const AdminDataCenterPage({super.key});
  @override
  State<AdminDataCenterPage> createState() => _AdminDataCenterPageState();
}

const _limit = 200;
const _sections = [
  'Overview',
  'Users',
  'Applications',
  'Opportunities',
  'Export',
  'Audit log',
];

class _AdminDataCenterPageState extends State<AdminDataCenterPage> {
  String _section = 'Overview';
  bool _loading = true;
  final Map<String, List<Map<String, dynamic>>> _docs = {};
  final Map<String, int> _counts = {};
  final Map<String, String> _errors = {};

  // Users filters.
  String _userQuery = '';
  String _userRole = 'All';
  String _userStatus = 'All';

  // Export options.
  String _exportDataset = 'users';
  String _exportFormat = 'csv';
  bool _exportAnonymized = true;

  @override
  void initState() {
    super.initState();
    AdminLog.record(action: 'view_data_center', targetType: 'data_center');
    _load();
  }

  Map<String, dynamic> _normalize(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = <String, dynamic>{'_id': doc.id};
    doc.data().forEach((key, value) {
      data[key] = value is Timestamp
          ? value.toDate().toUtc().toIso8601String()
          : value;
    });
    return data;
  }

  Future<void> _load() async {
    final db = FirebaseFirestore.instance;
    const listCollections = [
      'users',
      'applications',
      'opportunities',
      'reports',
    ];
    const countCollections = [
      'users',
      'posts',
      'gigs',
      'projects',
      'opportunities',
      'applications',
      'reports',
      'chats',
      'premiumSubscriptions',
    ];
    Future<void> loadList(String name) async {
      try {
        final snap = await db.collection(name).limit(_limit).get();
        _docs[name] = [for (final d in snap.docs) _normalize(d)];
      } on FirebaseException catch (e) {
        _docs[name] = [];
        _errors[name] = e.code;
      } catch (_) {
        _docs[name] = [];
        _errors[name] = 'unknown';
      }
    }

    Future<void> loadCount(String name) async {
      try {
        final snap = await db.collection(name).count().get();
        _counts[name] = snap.count ?? 0;
      } on FirebaseException catch (e) {
        _errors.putIfAbsent(name, () => e.code);
      } catch (_) {
        _errors.putIfAbsent(name, () => 'unknown');
      }
    }

    await Future.wait([
      for (final c in listCollections) loadList(c),
      for (final c in countCollections) loadCount(c),
    ]);
    await _loadPrivateContacts(db);
    if (mounted) setState(() => _loading = false);
  }

  /// Email/phone live in users/{uid}/private/{contact,phone}, not
  /// on the public profile doc. Admin reads them from there (rules
  /// allow admin) so the Users section and exports stay complete
  /// after the private-contact migration. Legacy public fields,
  /// if still present, are only a fallback.
  Future<void> _loadPrivateContacts(FirebaseFirestore db) async {
    final users = _docs['users'] ?? const [];
    await Future.wait([
      for (final u in users)
        () async {
          final uid = '${u['_id'] ?? ''}';
          if (uid.isEmpty) return;
          try {
            final base =
                db.collection('users').doc(uid).collection('private');
            final contact = await base.doc('contact').get();
            final phone = await base.doc('phone').get();
            final email = '${contact.data()?['email'] ?? ''}'.trim();
            final number = '${phone.data()?['phone'] ?? ''}'.trim();
            if (email.isNotEmpty) u['email'] = email;
            if (number.isNotEmpty) u['phone'] = number;
          } catch (_) {
            // Keep whatever the profile doc carried; export still works.
          }
        }(),
    ]);
  }

  List<Map<String, dynamic>> get _users => _docs['users'] ?? const [];
  List<Map<String, dynamic>> get _applications =>
      _docs['applications'] ?? const [];
  List<Map<String, dynamic>> get _opportunities =>
      _docs['opportunities'] ?? const [];

  String _str(Map<String, dynamic> doc, String key) =>
      '${doc[key] ?? ''}'.trim();

  String _nameOf(String uid) {
    for (final u in _users) {
      if (u['_id'] == uid) return _str(u, 'name');
    }
    return '';
  }

  Widget _permissionNote() {
    final denied = _errors.entries
        .where((e) => e.value == 'permission-denied')
        .map((e) => e.key)
        .toList();
    if (denied.isEmpty) return const SizedBox.shrink();
    return TCard(
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.lock_outline, color: Pal.gold),
        title: const Text(
          'Some data is not readable yet',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          'Firestore denied: ${denied.join(', ')}. The updated '
          'firestore.rules may still be waiting to be published '
          'from the Firebase Console.',
        ),
      ),
    );
  }

  Widget _chips(
    List<String> options,
    String selected,
    ValueChanged<String> onPick,
  ) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final option in options)
        ChoiceChip(
          label: Text(option),
          selected: option == selected,
          onSelected: (_) => onPick(option),
        ),
    ],
  );

  Widget _breakdown(String title, Map<String, int> counts) {
    if (counts.isEmpty) return const SizedBox.shrink();
    final entries = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return TCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          for (final e in entries) Text('${e.key}: ${e.value}'),
        ],
      ),
    );
  }

  List<Widget> _overview() {
    final openReports = (_docs['reports'] ?? const [])
        .where((r) => r['resolved'] != true)
        .length;
    final escrow = countBy(_applications, 'paymentStatus');
    String countLabel(String name) =>
        _counts.containsKey(name) ? '${_counts[name]}' : '—';
    final tiles = <Widget>[
      StatTile(countLabel('users'), 'Users', icon: Icons.people_outline),
      StatTile(countLabel('posts'), 'Posts', icon: Icons.article_outlined),
      StatTile(countLabel('gigs'), 'Gigs', icon: Icons.storefront_outlined),
      StatTile(
        countLabel('projects'),
        'Projects',
        icon: Icons.work_outline,
      ),
      StatTile(
        countLabel('opportunities'),
        'Opportunities',
        icon: Icons.school_outlined,
      ),
      StatTile(
        countLabel('applications'),
        'Applications',
        icon: Icons.assignment_outlined,
      ),
      StatTile(
        countLabel('chats'),
        'Chat threads (metadata)',
        icon: Icons.chat_bubble_outline,
      ),
      StatTile(
        countLabel('premiumSubscriptions'),
        'Premium payments',
        icon: Icons.workspace_premium_outlined,
      ),
      StatTile('$openReports', 'Open reports', icon: Icons.flag_outlined),
    ];
    return [
      for (var i = 0; i < tiles.length; i += 2)
        Row(
          children: [
            tiles[i],
            if (i + 1 < tiles.length) ...[
              const SizedBox(width: 8),
              tiles[i + 1],
            ] else
              const Spacer(),
          ],
        ),
      if (_users.length >= _limit || _applications.length >= _limit)
        Text(
          'Breakdowns below cover the first $_limit loaded documents.',
          style: const TextStyle(color: Pal.muted),
        ),
      _breakdown('Users by role', countBy(_users, 'role')),
      _breakdown(
        'Users by verification status',
        countBy(_users, 'verificationStatus'),
      ),
      _breakdown('Applications by status', countBy(_applications, 'status')),
      _breakdown('Escrow / payment states', escrow),
      _breakdown(
        'Opportunities by status',
        countBy(_opportunities, 'status'),
      ),
    ];
  }

  List<Widget> _usersSection() {
    final filtered = filterUsers(
      _users,
      query: _userQuery,
      role: _userRole,
      status: _userStatus,
    );
    return [
      TextField(
        decoration: const InputDecoration(
          labelText: 'Search name, email, phone, institute, roll…',
          prefixIcon: Icon(Icons.search),
          border: OutlineInputBorder(),
        ),
        onChanged: (value) => setState(() => _userQuery = value),
      ),
      const SizedBox(height: 8),
      _chips(
        const ['All', 'student', 'client', 'admin'],
        _userRole,
        (v) => setState(() => _userRole = v),
      ),
      const SizedBox(height: 8),
      _chips(
        const [
          'All',
          'pending',
          'verified',
          'rejected',
          'none',
          'approved',
          'banned',
        ],
        _userStatus,
        (v) => setState(() => _userStatus = v),
      ),
      const SizedBox(height: 8),
      Text(
        '${filtered.length} of ${_users.length} loaded users',
        style: const TextStyle(color: Pal.muted),
      ),
      if (filtered.isEmpty)
        const EmptyState(
          icon: Icons.people_outline,
          title: 'No users match',
          message: 'Try a different search or clear the filters.',
        ),
      for (final user in filtered)
        TCard(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: avatar(_str(user, 'name')),
            title: Text(
              _str(user, 'name').isEmpty ? 'Talaash user' : _str(user, 'name'),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              [
                _str(user, 'role'),
                _str(user, 'email'),
                _str(user, 'university'),
                if (_str(user, 'rollNumber').isNotEmpty)
                  'Roll ${_str(user, 'rollNumber')}',
                _str(user, 'verificationStatus'),
              ].where((s) => s.isNotEmpty).join(' · '),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => _AdminUserDetailPage(user: user),
              ),
            ),
          ),
        ),
    ];
  }

  List<Widget> _applicationsSection() {
    if (_applications.isEmpty) {
      return const [
        EmptyState(
          icon: Icons.assignment_outlined,
          title: 'No applications loaded',
          message: 'Applications will appear here once users apply.',
        ),
      ];
    }
    return [
      Text(
        '${_applications.length} loaded applications (who applied where)',
        style: const TextStyle(color: Pal.muted),
      ),
      for (final a in _applications)
        TCard(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.assignment_outlined,
              color: Pal.tealDeep,
            ),
            title: Text(
              '${_str(a, 'applicantName').isEmpty ? _nameOf(_str(a, 'applicantId')) : _str(a, 'applicantName')}'
              ' → ${_str(a, 'targetTitle')}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              [
                _str(a, 'targetType'),
                'Status: ${_str(a, 'status')}',
                if (_str(a, 'paymentStatus').isNotEmpty)
                  'Payment: ${_str(a, 'paymentStatus')}',
                if (_str(a, 'createdAt').isNotEmpty)
                  _str(a, 'createdAt').split('T').first,
              ].join(' · '),
            ),
          ),
        ),
    ];
  }

  List<Widget> _opportunitiesSection() {
    if (_opportunities.isEmpty) {
      return const [
        EmptyState(
          icon: Icons.school_outlined,
          title: 'No opportunities loaded',
          message: 'Posted opportunities will appear here.',
        ),
      ];
    }
    return [
      Text(
        '${_opportunities.length} loaded opportunities',
        style: const TextStyle(color: Pal.muted),
      ),
      for (final o in _opportunities)
        TCard(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.school_outlined, color: Pal.tealDeep),
            title: Text(
              _str(o, 'title'),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              [
                _str(o, 'organization'),
                'Posted by ${_str(o, 'ownerName').isEmpty ? _nameOf(_str(o, 'ownerId')) : _str(o, 'ownerName')}',
                'Status: ${_str(o, 'status')}',
                if (_str(o, 'deadline').isNotEmpty)
                  'Deadline ${_str(o, 'deadline').split('T').first}',
                '${o['applicationsCount'] ?? 0} applications',
              ].where((s) => s.isNotEmpty).join(' · '),
            ),
          ),
        ),
    ];
  }

  Future<void> _export() async {
    final docs = switch (_exportDataset) {
      'applications' => _applications,
      'opportunities' => _opportunities,
      _ => _users,
    };
    final dataset = buildDataset(
      _exportDataset,
      docs,
      anonymized: _exportAnonymized,
    );
    await Clipboard.setData(ClipboardData(text: dataset.render(_exportFormat)));
    await AdminLog.record(
      action: 'export_data',
      targetType: 'data_center',
      targetId: _exportDataset,
      details:
          'dataset=$_exportDataset format=$_exportFormat '
          'anonymized=$_exportAnonymized rows=${dataset.rows.length}',
    );
    if (mounted) {
      toast(
        context,
        'Copied ${dataset.rows.length} rows '
        '($_exportDataset, ${_exportFormat.toUpperCase()}'
        '${_exportAnonymized ? ', anonymized' : ', full'}) to clipboard.',
      );
    }
  }

  List<Widget> _exportSection() {
    final docs = switch (_exportDataset) {
      'applications' => _applications,
      'opportunities' => _opportunities,
      _ => _users,
    };
    final preview = buildDataset(
      _exportDataset,
      docs.take(3).toList(),
      anonymized: _exportAnonymized,
    ).render(_exportFormat);
    return [
      const Text(
        'Export copies to the clipboard — paste into a spreadsheet '
        'or save as a .csv/.json file. Student-card data and payment '
        'secrets (TID, payer number) are never exported. Every '
        'export is recorded in the audit log.',
        style: TextStyle(color: Pal.muted),
      ),
      sectionHeader('Dataset'),
      _chips(
        const ['users', 'applications', 'opportunities'],
        _exportDataset,
        (v) => setState(() => _exportDataset = v),
      ),
      sectionHeader('Format'),
      _chips(
        const ['csv', 'json'],
        _exportFormat,
        (v) => setState(() => _exportFormat = v),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Anonymized'),
        subtitle: const Text(
          'Hash names, emails, roll numbers and ids; phone column '
          'is dropped entirely. '
          '(SHA-256). Turn off only for a full admin export.',
        ),
        value: _exportAnonymized,
        onChanged: (v) => setState(() => _exportAnonymized = v),
      ),
      TButton(
        'Copy ${docs.length} rows to clipboard',
        icon: Icons.copy_outlined,
        onTap: _export,
      ),
      sectionHeader('Preview (first 3 rows)'),
      TCard(
        child: SelectableText(
          preview,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
        ),
      ),
    ];
  }

  List<Widget> _auditSection() => [
    StreamBuilder<List<Map<String, dynamic>>>(
      stream: AdminLog.watch(limit: 50),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
          return const SkeletonList(count: 2);
        }
        if (snap.hasError) {
          return const EmptyState(
            icon: Icons.history_outlined,
            title: 'Audit log could not be loaded',
            message:
                'Check your connection and admin access, then reopen '
                'this screen. Rules may still be waiting to publish.',
          );
        }
        final docs = snap.data ?? const [];
        if (docs.isEmpty) {
          return const EmptyState(
            icon: Icons.history_outlined,
            title: 'No admin actions yet',
            message: 'Data-center views and exports will be recorded here.',
          );
        }
        return Column(
          children: [
            for (final doc in docs)
              TCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.shield_outlined,
                    color: Pal.tealDeep,
                  ),
                  title: Text(
                    adminActionLabel(doc['action'] as String? ?? ''),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    [
                      '${doc['adminEmail'] ?? doc['adminId'] ?? ''}',
                      '${doc['details'] ?? ''}',
                      if (doc['createdAt'] is Timestamp)
                        (doc['createdAt'] as Timestamp)
                            .toDate()
                            .toLocal()
                            .toString()
                            .split('.')
                            .first,
                    ].where((s) => s.isNotEmpty).join(' · '),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return TPage(
      title: 'Data center',
      subtitle: 'Platform data, exports and audit — admin only.',
      tag: 'ADMIN / DATA CENTER',
      children: [
        _permissionNote(),
        _chips(
          _sections,
          _section,
          (v) => setState(() => _section = v),
        ),
        const SizedBox(height: 12),
        if (_loading)
          const SkeletonList(count: 3)
        else
          ...switch (_section) {
            'Users' => _usersSection(),
            'Applications' => _applicationsSection(),
            'Opportunities' => _opportunitiesSection(),
            'Export' => _exportSection(),
            'Audit log' => _auditSection(),
            _ => _overview(),
          },
      ],
    );
  }
}

/// Full admin view of one user + everything they applied to.
/// Opening it is audit-logged. Student-card URL/path is not shown.
class _AdminUserDetailPage extends StatefulWidget {
  const _AdminUserDetailPage({required this.user});
  final Map<String, dynamic> user;
  @override
  State<_AdminUserDetailPage> createState() => _AdminUserDetailPageState();
}

class _AdminUserDetailPageState extends State<_AdminUserDetailPage> {
  List<Map<String, dynamic>>? _applications;
  String? _error;

  String _str(String key) => '${widget.user[key] ?? ''}'.trim();
  String get _uid => _str('_id');

  @override
  void initState() {
    super.initState();
    AdminLog.record(
      action: 'view_user_data',
      targetType: 'user',
      targetId: _uid,
    );
    _loadApplications();
  }

  Future<void> _loadApplications() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('applications')
          .where('applicantId', isEqualTo: _uid)
          .limit(_limit)
          .get();
      if (!mounted) return;
      setState(() {
        _applications = [
          for (final d in snap.docs)
            {
              '_id': d.id,
              for (final e in d.data().entries)
                e.key: e.value is Timestamp
                    ? (e.value as Timestamp)
                          .toDate()
                          .toUtc()
                          .toIso8601String()
                    : e.value,
            },
        ];
      });
    } on FirebaseException catch (e) {
      if (mounted) setState(() => _error = e.code);
    } catch (_) {
      if (mounted) setState(() => _error = 'unknown');
    }
  }

  Widget _row(String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: Pal.muted,
              ),
            ),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final phone = _str('phone');
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    return TPage(
      title: _str('name').isEmpty ? 'Talaash user' : _str('name'),
      subtitle: 'Admin user detail — this view is audit-logged.',
      tag: 'ADMIN / USER DATA',
      children: [
        TCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _row('UID', _uid),
              _row('Email', _str('email')),
              _row('Phone', phone),
              _row('Phone public', '${widget.user['showPhone'] ?? false}'),
              _row('Role', _str('role')),
              _row('Institute', _str('university')),
              _row('Degree', _str('degree')),
              _row('Semester', _str('semester')),
              _row('Roll number', _str('rollNumber')),
              _row('Verification method', _str('verificationMethod')),
              _row('Verification status', _str('verificationStatus')),
              _row('Verified tick', '${widget.user['verified'] ?? false}'),
              _row('Company', _str('company')),
              _row('Company status', _str('companyStatus')),
              _row('City', _str('city')),
              _row('CGPA', _str('cgpa')),
              _row('Skills', _str('skills')),
              _row('Banned', '${widget.user['banned'] ?? false}'),
              _row('Account status', _str('accountStatus')),
              _row(
                'Account created',
                _str('createdAt').split('T').first,
              ),
            ],
          ),
        ),
        if (digits.isNotEmpty)
          TButton(
            'WhatsApp this user',
            icon: Icons.chat_bubble_outline,
            outline: true,
            onTap: () => launchUrl(
              Uri.parse('https://wa.me/$digits'),
              mode: LaunchMode.externalApplication,
            ),
          ),
        sectionHeader('Their applications'),
        if (_error != null)
          EmptyState(
            icon: Icons.lock_outline,
            title: 'Applications could not be loaded',
            message: _error == 'permission-denied'
                ? 'Firestore denied the read — the updated rules may '
                      'still be waiting to be published.'
                : 'Check your connection and reopen this screen.',
          )
        else if (_applications == null)
          const SkeletonList(count: 2)
        else if (_applications!.isEmpty)
          const EmptyState(
            icon: Icons.assignment_outlined,
            title: 'No applications',
            message: 'This user has not applied to anything yet.',
          )
        else
          for (final a in _applications!)
            TCard(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.assignment_outlined,
                  color: Pal.tealDeep,
                ),
                title: Text(
                  '${a['targetTitle'] ?? ''}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  [
                    '${a['targetType'] ?? ''}',
                    'Status: ${a['status'] ?? ''}',
                    if ('${a['paymentStatus'] ?? ''}'.isNotEmpty)
                      'Payment: ${a['paymentStatus']}',
                    if ('${a['createdAt'] ?? ''}'.isNotEmpty)
                      '${a['createdAt']}'.split('T').first,
                  ].join(' · '),
                ),
              ),
            ),
      ],
    );
  }
}
