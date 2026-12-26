import 'package:flutter/material.dart';
import '../../../core/router.dart';
import '../../../data/store.dart';
import '../../../shared/widgets/pieces.dart';
import '../../../shared/widgets/states.dart';
import '../../../core/parity.dart';

class PostDetailsPage extends StatefulWidget {
  const PostDetailsPage({super.key});
  @override
  State<PostDetailsPage> createState() => _PostDetailsPageState();
}

class _PostDetailsPageState extends State<PostDetailsPage> {
  final controller = TextEditingController();
  final form = GlobalKey<FormState>();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  /// Comments are stored as "Author: text" — show the real author
  /// name and avatar, never the viewer's own identity.
  (String, String) _parse(String comment) {
    final i = comment.indexOf(': ');
    if (i <= 0) return ('Talaash user', comment);
    return (comment.substring(0, i), comment.substring(i + 2));
  }

  @override
  Widget build(BuildContext context) {
    final s = TalaashScope.of(context);
    // Exact match only: the store helper falls back to the first
    // post, which would silently show the wrong conversation.
    final p = s.posts.where((x) => x.id == s.activePostId).firstOrNull;
    if (p == null) {
      return TPage(
        title: 'Post unavailable',
        subtitle: 'This post may have been deleted.',
        tag: 'COMMUNITY / POST',
        children: [
          EmptyState(
            icon: Icons.article_outlined,
            title: 'Post not found',
            message:
                'The post you opened is no longer available. Browse the feed for the latest updates.',
            ctaLabel: 'Open explore feed',
            onCta: () => Nav.replace(context, 'explore_feed'),
          ),
        ],
      );
    }
    return TPage(
      title: 'Post conversation',
      subtitle: 'Join the discussion and exchange ideas.',
      tag: 'COMMUNITY / POST',
      children: [
        postTile(context, p),
        sectionHeader('Comments · ${p.comments.length}'),
        if (p.comments.isEmpty)
          TCard(child: secondary('No comments yet. Start the conversation.')),
        for (var ci = 0; ci < p.comments.length; ci++)
          Builder(
            builder: (context) {
              final detail = ci < p.commentDetails.length
                  ? p.commentDetails[ci]
                  : null;
              final (parsedAuthor, parsedText) = _parse(p.comments[ci]);
              final author = detail != null && detail.author.isNotEmpty
                  ? detail.author
                  : parsedAuthor;
              final text = detail != null && detail.text.isNotEmpty
                  ? detail.text
                  : parsedText;
              final member = s.members
                  .where(
                    (m) => detail?.authorId != null
                        ? m.uid == detail!.authorId
                        : m.name == author,
                  )
                  .firstOrNull;
              final photo =
                  detail?.authorPhoto ??
                  (author == s.name
                      ? (s.photoUrl.isEmpty ? null : s.photoUrl)
                      : member?.photoUrl);
              final authorUid =
                  detail?.authorId ??
                  member?.uid ??
                  (author == s.name ? s.uid : null);
              return TCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    clickableAvatar(
                      context,
                      author,
                      radius: 17,
                      photoUrl: photo,
                      uid: authorUid,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          InkWell(
                            onTap: authorUid == null
                                ? null
                                : () => openProfileByUid(context, authorUid),
                            child: Text(
                              author,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(text),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        TCard(
          child: Form(
            key: form,
            child: Column(
              children: [
                TInput(
                  'Write a thoughtful comment',
                  controller: controller,
                  validator: requiredText,
                  maxLines: 2,
                  maxLength: Limits.comment,
                ),
                SizedBox(
                  width: double.infinity,
                  child: TButton(
                    'Publish comment',
                    onTap: () {
                      if (!form.currentState!.validate()) return;
                      if (!s.canInteract) {
                        toast(context, s.verificationBanner);
                        return;
                      }
                      s.comment(p, controller.text.trim());
                      controller.clear();
                      toast(context, 'Comment published');
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
