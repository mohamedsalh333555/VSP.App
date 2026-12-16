import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/providers/auth_provider.dart';
import '../../../../core/repositories/team/team_consent_workflow.dart';
import '../../../../core/repositories/team_repository.dart';
import '../../../../core/ui/tokens/vsp_tokens.dart';
import '../../../../core/utils/vsp_feedback.dart';

class TeamInvitationInbox extends StatefulWidget {
  const TeamInvitationInbox({
    super.key,
    required this.userId,
    required this.repository,
    required this.onAccepted,
  });
  final String userId;
  final TeamRepository repository;
  final Future<void> Function() onAccepted;

  @override
  State<TeamInvitationInbox> createState() => _TeamInvitationInboxState();
}

class _TeamInvitationInboxState extends State<TeamInvitationInbox> {
  late Future<List<TeamMembershipInvitation>> _rows;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _rows = widget.repository.getPendingTeamInvitations(widget.userId);
  }

  @override
  void didUpdateWidget(covariant TeamInvitationInbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId ||
        oldWidget.repository != widget.repository) {
      _busy = false;
      _rows = widget.repository.getPendingTeamInvitations(widget.userId);
    }
  }

  void _refresh() => setState(() {
    _rows = widget.repository.getPendingTeamInvitations(widget.userId);
  });

  Future<void> _answer(
    TeamMembershipInvitation row,
    bool accept,
    bool ar,
  ) async {
    final auth = context.read<AuthProvider>();
    final userId = widget.userId;
    if (_busy || auth.currentUser?.uid != userId) return;
    setState(() => _busy = true);
    try {
      await widget.repository.answerTeamInvitation(row.id, accept: accept);
      if (!mounted || auth.currentUser?.uid != userId) return;
      _refresh();
      VSPFeedback.showSuccess(
        context,
        accept
            ? (ar
                  ? 'قبلت الدعوة وانضميت للفريق.'
                  : 'Invitation accepted. You joined the team.')
            : (ar ? 'رفضت الدعوة.' : 'Invitation declined.'),
      );
      if (accept) await widget.onAccepted();
    } catch (_) {
      if (!mounted || auth.currentUser?.uid != userId) return;
      _refresh();
      VSPFeedback.showError(
        context,
        ar
            ? 'مقدرناش نأكد الرد. راجع الدعوة تاني.'
            : 'Could not confirm your response. Check the invitation again.',
      );
    } finally {
      if (mounted && widget.userId == userId) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = context.select<AuthProvider, String?>(
      (auth) => auth.currentUser?.uid,
    );
    if (signedIn != widget.userId) return const SizedBox.shrink();
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    return FutureBuilder<List<TeamMembershipInvitation>>(
      future: _rows,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox.shrink();
        }
        if (snapshot.hasError) {
          return TextButton(
            onPressed: _refresh,
            child: Text(
              ar
                  ? 'مش قادرين نحمّل دعوات الفريق. حاول تاني.'
                  : 'Could not load team invitations. Try again.',
            ),
          );
        }
        final now = DateTime.now();
        final active = (snapshot.data ?? const <TeamMembershipInvitation>[])
            .where((row) => row.expiresAt.isAfter(now))
            .toList();
        if (active.isEmpty) return const SizedBox.shrink();
        return Card(
          color: VSPColors.surface,
          child: Padding(
            padding: const EdgeInsets.all(VSPSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ar ? 'دعوات الفريق' : 'Team invitations',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                for (final invite in active) ...[
                  const SizedBox(height: VSPSpacing.sm),
                  Text(
                    invite.teamName.isEmpty
                        ? (ar
                              ? 'دعوة للانضمام لفريق'
                              : 'Invitation to join a team')
                        : invite.teamName,
                  ),
                  Wrap(
                    spacing: VSPSpacing.sm,
                    children: [
                      FilledButton(
                        onPressed: _busy
                            ? null
                            : () => _answer(invite, true, ar),
                        child: Text(ar ? 'قبول الدعوة' : 'Accept invitation'),
                      ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => _answer(invite, false, ar),
                        child: Text(ar ? 'رفض الدعوة' : 'Decline invitation'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
