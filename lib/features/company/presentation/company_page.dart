import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../core/structure.dart';
import '../../../core/theme.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/member_tile.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';

/// Company pages: a client account IS a company page (name, type,
/// industry, city, description, logo = profile photo, posts and
/// projects/gigs, real follower count). Students follow companies
/// and get notified when the company publishes; people who
/// affiliated themselves with the company are listed as its people.

class DiscoverCompaniesPage extends StatefulWidget {
  const DiscoverCompaniesPage({super.key});
  @override
  State<DiscoverCompaniesPage> createState() => _DiscoverCompaniesPageState();
}

class _DiscoverCompaniesPageState extends State<DiscoverCompaniesPage> {
  final _search = TextEditingController();
  String _query = '';
  String _industry = 'All';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final industries = <String>{
      'All',
      for (final c in s.companies)
        if (c.industry.trim().isNotEmpty) c.industry.trim(),
    }.toList();
    final visible = s.companies.where((c) {
      if (_industry != 'All' && c.industry.trim() != _industry) return false;
      if (_query.isEmpty) return true;
      final haystack =
          '${companyDisplayName(c.company, c.name)} ${c.businessType} '
                  '${c.industry} ${c.city} ${c.about}'
              .toLowerCase();
      return _query
          .toLowerCase()
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .every(haystack.contains);
    }).toList();
    return TPage(
      title: 'Discover companies',
      subtitle:
          'Follow companies to get notified when they post opportunities.',
      tag: 'COMPANIES',
      children: [
        if (s.role == 'client') ...[
          TButton(
            'View my company page',
            icon: Icons.business_outlined,
            onTap: () {
              s.activeMemberId = null;
              Nav.go(context, 'company_page');
            },
          ),
          space,
        ],
        TCard(
          child: TextField(
            controller: _search,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'Search companies, industry or city',
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() {
                        _search.clear();
                        _query = '';
                      }),
                    ),
            ),
            onChanged: (v) => setState(() => _query = v.trim()),
          ),
        ),
        if (industries.length > 1) ...[
          Wrap(
            spacing: 7,
            runSpacing: 6,
            children: [
              for (final industry in industries)
                ChoiceChip(
                  label: Text(industry),
                  selected: _industry == industry,
                  onSelected: (_) => setState(() => _industry = industry),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        sectionHeader('${visible.length} companies'),
        if (s.loading && s.members.isEmpty) const SkeletonList(),
        for (final c in visible) CompanyTile(company: c),
        if (!s.loading && visible.isEmpty)
          EmptyState(
            icon: Icons.business_outlined,
            title: s.companies.isEmpty ? 'No companies yet' : 'No matches',
            message: s.companies.isEmpty
                ? 'When businesses join Talaash as clients, their company pages will appear here.'
                : 'Try another name, industry or city.',
            ctaLabel: _query.isEmpty && _industry == 'All'
                ? null
                : 'Clear filters',
            onCta: () => setState(() {
              _search.clear();
              _query = '';
              _industry = 'All';
            }),
          ),
      ],
    );
  }
}

/// One company card: logo, name, type · industry · city, real
/// follower count and follow/unfollow.
class CompanyTile extends StatelessWidget {
  const CompanyTile({super.key, required this.company});
  final TMember company;

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final c = company;
    final meta = [
      if (c.businessType.trim().isNotEmpty) c.businessType.trim(),
      if (c.industry.trim().isNotEmpty) c.industry.trim(),
      if (c.city.trim().isNotEmpty) c.city.trim(),
    ].join(' · ');
    return TCard(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          s.activeMemberId = c.id;
          Nav.go(context, 'company_page');
        },
        child: Row(
          children: [
            avatar(
              companyDisplayName(c.company, c.name),
              radius: 27,
              photoUrl: c.photoUrl,
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    companyDisplayName(c.company, c.name),
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  if (meta.isNotEmpty) secondary(meta),
                  secondary(
                    c.followers == 1
                        ? '1 follower'
                        : '${c.followers} followers',
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () => s.toggleFollow(c),
              child: Text(c.followingByMe ? 'Following' : 'Follow'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Public company page for the active member (a client), or my own
/// page when I am the client and no member is selected.
class CompanyPage extends StatelessWidget {
  const CompanyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    final member = s.members
        .where((m) => m.id == s.activeMemberId && m.role == 'client')
        .firstOrNull;
    final isMine = member == null && s.role == 'client';
    if (member == null && !isMine) {
      return TPage(
        title: 'Company not found',
        subtitle: 'This company page may no longer be available.',
        tag: 'COMPANY',
        children: [
          EmptyState(
            icon: Icons.business_outlined,
            title: 'Company not found',
            message: 'Browse companies to find businesses on Talaash.',
            ctaLabel: 'Discover companies',
            onCta: () => Nav.replace(context, 'companies'),
          ),
        ],
      );
    }
    final uid = isMine ? s.uid : member!.uid;
    final displayName = isMine
        ? s.companyDisplayNameValue
        : companyDisplayName(member!.company, member.name);
    final type = isMine ? s.businessType : member!.businessType;
    final industry = isMine ? s.industry : member!.industry;
    final city = isMine ? s.city : member!.city;
    final about = isMine ? s.about : member!.about;
    final photo = isMine
        ? (s.photoUrl.isEmpty ? null : s.photoUrl)
        : member!.photoUrl;
    final followers = isMine ? s.myFollowers : member!.followers;
    final meta = [
      if (type.trim().isNotEmpty) type.trim(),
      if (industry.trim().isNotEmpty) industry.trim(),
      if (city.trim().isNotEmpty) city.trim(),
    ].join(' · ');
    final posts = s.posts.where((p) => p.ownerId == uid).toList();
    final projects = s.projects.where((p) => p.ownerId == uid).toList();
    final gigs = s.gigs.where((g) => g.ownerId == uid).toList();
    final people = uid == null ? <TMember>[] : s.companyPeople(uid);
    return TPage(
      title: displayName,
      subtitle: meta.isEmpty ? 'Company on Talaash' : meta,
      tag: 'COMPANY',
      children: [
        TCard(
          color: Pal.lilac,
          child: Column(
            children: [
              avatar(displayName, radius: 44, photoUrl: photo),
              space,
              tTitle(displayName, size: 26),
              if (meta.isNotEmpty) secondary(meta),
              const SizedBox(height: 8),
              tag(followers == 1 ? '1 follower' : '$followers followers'),
            ],
          ),
        ),
        if (isMine)
          TButton(
            'Edit company page',
            icon: Icons.edit_outlined,
            onTap: () => Nav.go(context, 'edit_profile'),
          )
        else ...[
          TButton(
            member!.followingByMe ? 'Following' : 'Follow company',
            icon: member.followingByMe
                ? Icons.check_rounded
                : Icons.person_add_alt_1,
            onTap: () => s.toggleFollow(member),
          ),
          if (member.followingByMe) ...[
            space,
            TButton(
              member.mutedByMe
                  ? 'Unmute notifications'
                  : 'Mute notifications',
              outline: true,
              icon: member.mutedByMe
                  ? Icons.notifications_active_outlined
                  : Icons.notifications_off_outlined,
              onTap: () => s.toggleMuteAuthor(member),
            ),
          ],
          space,
          TButton(
            'Message',
            outline: true,
            icon: Icons.chat_bubble_outline,
            onTap: () async {
              final opened = await TalaashScope.messages(
                context,
              ).startChatWith(member);
              if (!context.mounted) return;
              if (opened) {
                Nav.go(context, 'chat_conversation');
              } else {
                toast(
                  context,
                  'Could not start the conversation. Check your connection and try again.',
                );
              }
            },
          ),
        ],
        if (about.trim().isNotEmpty)
          TCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [tTitle('About'), space, secondary(about.trim())],
            ),
          ),
        sectionHeader('Opportunities (${projects.length + gigs.length})'),
        if (projects.isEmpty && gigs.isEmpty)
          TCard(
            child: secondary(
              'No open opportunities yet. Follow this company to be notified when they post.',
            ),
          ),
        for (final p in projects) projectTile(context, p),
        for (final g in gigs) gigTile(context, g),
        sectionHeader('Posts (${posts.length})'),
        if (posts.isEmpty)
          TCard(child: secondary('This company has not posted yet.')),
        for (final p in posts.take(10)) postTile(context, p),
        sectionHeader('People (${people.length})'),
        if (people.isEmpty)
          TCard(
            child: secondary(
              'Nobody has added this company to their profile yet.',
            ),
          ),
        for (final person in people)
          MemberTile(
            member: person,
            trailing: person.companyRole.trim().isEmpty
                ? null
                : tag(person.companyRole.trim()),
          ),
      ],
    );
  }
}
