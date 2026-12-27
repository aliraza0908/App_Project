import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/app_scope.dart';
import '../../../data/referral_repository.dart';
import '../domain/referral_logic.dart';

/// Invite friends: personal link/code, WhatsApp share, real
/// joined/verified counts, badge + Premium-day milestones and an
/// opt-in leaderboard. Invited clicks are counted on the web link.
class ReferralPage extends StatefulWidget {
  const ReferralPage({super.key});
  @override
  State<ReferralPage> createState() => _ReferralPageState();
}

class _ReferralPageState extends State<ReferralPage> {
  final _repo = ReferralRepository();
  final _codeController = TextEditingController();
  bool _loading = true;
  String? _error;
  String _code = '';
  bool _optIn = false;
  String? _badge;
  DateTime? _premiumUntil;
  int _joined = 0;
  int _verified = 0;
  int _flagged = 0;
  List<({String name, String place, int verified, bool isMe})> _board = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final s = TalaashScope.of(context);
    final uid = s.uid;
    if (uid == null) {
      setState(() {
        _loading = false;
        _error = 'Sign in to get your invite link.';
      });
      return;
    }
    try {
      final state = await _repo.loadOwnState(uid, s.name);
      final verified = await _repo.syncRewards(uid);
      final rows = await _repo.myReferrals(uid);
      final board = state.leaderboardOptIn
          ? await _repo.leaderboard(uid)
          : <({String name, String place, int verified, bool isMe})>[];
      if (!mounted) return;
      setState(() {
        _code = state.code;
        _optIn = state.leaderboardOptIn;
        _badge = milestoneFor(verified)?.badge ?? state.badge;
        _premiumUntil = state.premiumUntil;
        _joined = rows.length;
        _verified = verified;
        _flagged = rows.where((r) => r['flagStatus'] == 'flagged').length;
        _board = board;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load referrals. Check your connection.';
      });
    }
  }

  Future<void> _claim() async {
    final s = TalaashScope.of(context);
    final uid = s.uid;
    if (uid == null) return;
    final error = await _repo.claimInvite(
      uid: uid,
      code: _codeController.text,
      myEmail: s.email,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error ?? 'Invite recorded. Welcome to Talaash!')),
    );
    if (error == null) _codeController.clear();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Invite friends')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!),
              TextButton(onPressed: _load, child: const Text('Try again')),
            ],
          ),
        ),
      );
    }
    final link = referralLink(_code);
    final next = nextMilestone(_verified);
    return Scaffold(
      appBar: AppBar(title: const Text('Invite friends')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Invite friends, earn rewards',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Share your link. When a friend joins and verifies, it counts '
            'toward your badge and Premium days. No cash — recognition '
            'and Premium time.',
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Your code: $_code'),
                  const SizedBox(height: 8),
                  SelectableText(link),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      FilledButton(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: link));
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Link copied')),
                          );
                        },
                        child: const Text('Copy link'),
                      ),
                      const SizedBox(width: 12),
                      FilledButton(
                        onPressed: () => launchUrl(
                          Uri.parse(whatsappShareUrl(_code)),
                          mode: LaunchMode.externalApplication,
                        ),
                        child: const Text('WhatsApp'),
                      ),
                    ],
                  ),
                  if (_badge != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Your badge: $_badge'
                      '${_premiumUntil != null ? ' · Premium until ${_premiumUntil!.toLocal().toString().split(' ').first}' : ''}',
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _CountCard(label: 'Joined', value: _joined),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _CountCard(label: 'Verified', value: _verified),
              ),
            ],
          ),
          if (_flagged > 0) ...[
            const SizedBox(height: 8),
            Text(
              '$_flagged referral${_flagged > 1 ? 's are' : ' is'} under a quick review before counting.',
            ),
          ],
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Rewards',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                  if (next != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${next.verified - _verified} more verified friend${next.verified - _verified > 1 ? 's' : ''} to reach ${next.badge}'
                      '${next.premiumDays > 0 ? ' (+${next.premiumDays} Premium days)' : ''}.',
                    ),
                  ],
                  const SizedBox(height: 10),
                  for (final m in referralMilestones)
                    ListTile(
                      dense: true,
                      leading: Icon(
                        _verified >= m.verified
                            ? Icons.check_circle
                            : Icons.circle_outlined,
                      ),
                      title: Text('${m.badge} — ${m.verified} verified'),
                      trailing: Text(
                        m.premiumDays > 0
                            ? '+${m.premiumDays} Premium days'
                            : 'Badge',
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Referral leaderboard',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Row(
                        children: [
                          const Text('Show me'),
                          Switch(
                            value: _optIn,
                            onChanged: (value) async {
                              final uid = TalaashScope.of(context).uid;
                              if (uid == null) return;
                              setState(() => _optIn = value);
                              await _repo.setLeaderboardOptIn(uid, value);
                              _load();
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (!_optIn)
                    const Text(
                      'The leaderboard is opt-in. Turn on “Show me” to appear with your verified count.',
                    )
                  else if (_board.isEmpty)
                    const Text('No verified referrals yet — be the first.')
                  else
                    for (var i = 0; i < _board.length; i++)
                      ListTile(
                        dense: true,
                        title: Text(
                          '${i + 1}. ${_board[i].name}${_board[i].place.isEmpty ? '' : ' — ${_board[i].place}'}',
                          style: TextStyle(
                            fontWeight: _board[i].isMe
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        trailing: Text('${_board[i].verified} verified'),
                      ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Were you invited?',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Enter your friend’s invite code once so they get credit.',
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _codeController,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            hintText: 'Invite code',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      FilledButton(
                        onPressed: _claim,
                        child: const Text('Record'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard({required this.label, required this.value});
  final String label;
  final int value;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            '$value',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          Text(label),
        ],
      ),
    ),
  );
}
