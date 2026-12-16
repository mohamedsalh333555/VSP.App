import 'dart:async';

import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../core/models/chat_model.dart';
import '../../../core/repositories/chat_repository.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/ui/vsp_ui.dart';
import '../../../core/ui/tokens/vsp_tokens.dart';
import '../../../core/ui/tokens/vsp_type_size.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/services/support_service.dart';
import '../../../shared/widgets/vsp_back_button.dart';
import '../../../data/models.dart';
import '../widgets/chat/chat_message_bubble.dart';
import '../widgets/chat/chat_input_bar.dart';
import '../widgets/chat/chat_app_bar_title.dart';
import '../widgets/chat/chat_system_banner.dart';
import '../widgets/chat/chat_dialogs.dart';
import '../widgets/chat/chat_call_utils.dart';

class ChatScreen extends StatefulWidget {
  static String? _activeBookingId;
  static String? get activeBookingId => _activeBookingId;
  final Booking? booking;
  final String? conversationId;
  final String? conversationTitle;
  final String? otherUserId;
  final bool isSupportChat;
  final String? reportContextType;
  final String? reportContextId;
  final String? reportBookingId;

  const ChatScreen({
    super.key,
    required this.booking,
    this.conversationId,
    this.conversationTitle,
    this.otherUserId,
    this.isSupportChat = false,
    this.reportContextType,
    this.reportContextId,
    this.reportBookingId,
  });

  const ChatScreen.conversation({
    super.key,
    required this.conversationId,
    required String title,
    this.otherUserId,
    this.reportContextType,
    this.reportContextId,
    this.reportBookingId,
  })  : booking = null,
        conversationTitle = title,
        isSupportChat = false;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  late final _repository = context.read<ChatRepository?>() ?? ChatRepository();
  Stream<List<ChatMessage>>? _messagesStream;
  String? _streamConversationId;
  bool _isSending = false;
  bool _canSend = false;
  bool _checkingPolicy = true;
  bool _policyUnavailable = false;
  bool _refreshingPolicy = false;
  bool _sendUnconfirmed = false;
  String? _ownerId;
  late final String _openedConversation;
  Timer? _policyTimer;
  final _sendAttempts = <String, String>{};


  String get _conversationKey => widget.conversationId ?? widget.booking?.id ?? '';

  bool _ownsConversation(String? userId) =>
      userId != null && userId.isNotEmpty && userId == _ownerId &&
      _conversationKey == _openedConversation && _conversationKey.isNotEmpty;

  bool _stillOwnsConversation() =>
      mounted && _ownsConversation(context.read<AuthProvider>().currentUser?.id);

  Future<void> _loadPolicy() async {
    if (_refreshingPolicy || !_stillOwnsConversation()) return;
    _refreshingPolicy = true;
    try {
      final allowed = await _repository.canWriteConversation(_openedConversation);
      if (!_stillOwnsConversation()) return;
      setState(() {
        _checkingPolicy = false;
        _canSend = allowed;
        _policyUnavailable = false;
      });
    } catch (_) {
      if (!_stillOwnsConversation()) return;
      setState(() {
        _checkingPolicy = false;
        _canSend = false;
        _policyUnavailable = true;
      });
    } finally {
      _refreshingPolicy = false;
    }
  }

  Stream<List<ChatMessage>> _getMessagesStream(String currentUserId) {
    if (_messagesStream != null && _streamConversationId == _conversationKey) return _messagesStream!;
    _streamConversationId = _conversationKey;
    _messagesStream = _repository.getChatMessages(_conversationKey, currentUserId: currentUserId);
    return _messagesStream!;
  }

  String? _reportTarget(String currentUserId) {
    if (widget.otherUserId != null && widget.otherUserId!.isNotEmpty) return widget.otherUserId;
    final b = widget.booking;
    if (b == null) return null;
    return <String>[b.ownerId, b.createdByUserId, ...b.joinedUserIds]
        .firstWhere((id) => id.isNotEmpty && id != currentUserId, orElse: () => '');
  }

  String _reportContextType() => widget.booking?.bookingType == BookingType.challenge ? 'challenge' : 'booking';

  @override
  void initState() {
    super.initState();
    _ownerId = context.read<AuthProvider>().currentUser?.id;
    _openedConversation = _conversationKey;
    ChatScreen._activeBookingId = widget.booking?.id;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!_stillOwnsConversation()) return;
      await _loadPolicy();
      if (!_stillOwnsConversation()) return;
      await _repository.markMessagesAsRead(_openedConversation, _ownerId!);
    });
    _policyTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!_isSending) unawaited(_loadPolicy());
    });
  }

  @override
  void dispose() {
    if (ChatScreen._activeBookingId == widget.booking?.id) {
      ChatScreen._activeBookingId = null;
    }
    _policyTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    if (_isSending || !_canSend || !_stillOwnsConversation()) return;
    final auth = context.read<AuthProvider>();
    final user = auth.userModel;
    final text = _messageController.text.trim();
    if (user == null || user.uid != _ownerId || text.isEmpty) return;

    // The same draft keeps the same attempt ID even if the response was lost.
    final request = _sendAttempts.putIfAbsent(text, () => const Uuid().v4());
    setState(() {
      _isSending = true;
      _sendUnconfirmed = false;
    });
    try {
      final result = await _repository.sendMessage(
        _openedConversation,
        ChatMessage(
          id: request,
          senderId: user.uid,
          senderName: user.name ?? 'VSP User',
          text: text,
          timestamp: DateTime.now(),
        ),
      );
      if (!_stillOwnsConversation()) return;
      final confirmedId = result['message_id'];
      if (result['success'] != true || confirmedId is! String || confirmedId.isEmpty) {
        setState(() => _sendUnconfirmed = true);
        await _loadPolicy();
        return;
      }
      _sendAttempts.remove(text);
      if (_messageController.text.trim() == text) _messageController.clear();
      unawaited(AnalyticsService.logChatMessageSent(widget.booking?.bookingType.name ?? 'direct'));
      await _loadPolicy();
    } catch (_) {
      if (_stillOwnsConversation()) {
        setState(() => _sendUnconfirmed = true);
        await _loadPolicy();
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final currentUserId = auth.currentUser?.id ?? '';
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    if (!_ownsConversation(currentUserId)) {
      return VSPScaffold(
        appBar: AppBar(leading: const VSPBackButton()),
        body: Center(child: Text(ar ? 'المحادثة مش متاحة' : 'Conversation unavailable')),
      );
    }
    final targetUserId = _reportTarget(currentUserId);
    final hasBookingBanner = widget.booking != null;

    return VSPScaffold(
      backgroundColor: VSPColors.background,
      appBar: AppBar(
        backgroundColor: VSPColors.surface,
        elevation: 0,
        leading: const VSPBackButton(),
        toolbarHeight: MediaQuery.textScalerOf(context).scale(1) > 1.3 ? 72 : null,
        title: widget.booking != null
            ? ChatAppBarTitle(booking: widget.booking!, currentUserId: currentUserId)
            : Text(
                widget.conversationTitle ?? (ar ? 'المحادثة' : 'Conversation'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
        actions: [
          if (widget.booking != null)
            IconButton(
              icon: const Icon(Iconsax.call_calling_copy, color: VSPColors.accent, size: 20),
              tooltip: ar ? 'اتصال' : 'Call',
              onPressed: () => ChatCallUtils.makeCall(context, booking: widget.booking!, currentUserId: currentUserId),
            ),
          if (targetUserId != null && targetUserId.isNotEmpty)
            PopupMenuButton<String>(
              icon: const Icon(Iconsax.more_copy, color: VSPColors.textPrimary),
              color: VSPColors.surface,
              onSelected: (value) {
                if (!_stillOwnsConversation()) return;
                if (value == 'support') {
                  unawaited(SupportService().openSupport(context, category: 'booking', booking: widget.booking));
                } else if (value == 'report') {
                  ChatDialogs.showReportDialog(
                    context,
                    currentUserId: currentUserId,
                    targetUserId: targetUserId,
                    contextId: widget.reportContextId ?? widget.booking?.id ?? _conversationKey,
                    contextType: widget.reportContextType ?? (widget.booking == null ? 'booking' : _reportContextType()),
                    bookingId: widget.reportBookingId ?? widget.booking?.id,
                    conversationId: widget.conversationId,
                  );
                } else if (value == 'block') {
                  ChatDialogs.showBlockUserDialog(
                    context,
                    targetUserId: targetUserId,
                  );
                } else if (value == 'delete') {
                  ChatDialogs.showConfirmDeleteConversationDialog(
                    context,
                    currentUserId: currentUserId,
                    conversationId: _conversationKey,
                  );
                }
              },
              itemBuilder: (_) => [
                if (widget.booking != null)
                  PopupMenuItem(
                    value: 'support',
                    child: Text(ar ? 'مساعدة بخصوص الحجز' : 'Help with this booking'),
                  ),
                PopupMenuItem(
                  value: 'report',
                  child: Row(children: [
                    const Icon(Iconsax.flag_copy, color: VSPColors.warning, size: 18),
                    const SizedBox(width: VSPSpacing.sm),
                    Text(ar ? 'إبلاغ عن المستخدم' : 'Report User', style: const TextStyle(color: Colors.white, fontSize: VspTypeSize.bodySmall)),
                  ]),
                ),
                PopupMenuItem(
                  value: 'block',
                  child: Row(children: [
                    const Icon(Iconsax.slash_copy, color: VSPColors.error, size: 18),
                    const SizedBox(width: VSPSpacing.sm),
                    Text(ar ? 'حظر المستخدم' : 'Block User', style: const TextStyle(color: Colors.white, fontSize: VspTypeSize.bodySmall)),
                  ]),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(children: [
                    const Icon(Iconsax.trash_copy, color: VSPColors.error, size: 18),
                    const SizedBox(width: VSPSpacing.sm),
                    Text(ar ? 'حذف المحادثة' : 'Delete Conversation', style: const TextStyle(color: VSPColors.error, fontSize: VspTypeSize.bodySmall)),
                  ]),
                ),
              ],
            ),
        ],
      ),
      body: Column(children: [
        if (_checkingPolicy) const LinearProgressIndicator(minHeight: 2, color: VSPColors.accent),
        Expanded(
          key: ValueKey((currentUserId, _openedConversation)),
          child: StreamBuilder<List<ChatMessage>>(
            stream: _getMessagesStream(currentUserId),
            builder: (context, snapshot) {
              final messages = snapshot.data ?? [];
              return ListView.builder(
                controller: _scrollController,
                reverse: true,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                itemCount: messages.length + (hasBookingBanner ? 1 : 0),
                itemBuilder: (context, index) {
                  if (hasBookingBanner && index == messages.length) {
                    return ChatSystemBanner(booking: widget.booking, currentUserId: currentUserId, isSpecialChat: false);
                  }
                  final message = messages[index];
                  return ChatMessageBubble(
                    message: message,
                    isMe: message.senderId == currentUserId,
                    booking: widget.booking,
                    isHost: widget.booking != null && message.senderId == widget.booking!.createdByUserId,
                  );
                },
              );
            },
          ),
        ),
        if (_policyUnavailable)
          TextButton(
            onPressed: _loadPolicy,
            child: Text(ar ? 'تعذّر التحقق من المحادثة. حاول تاني' : 'Could not check messaging. Try again'),
          )
        else if (!_checkingPolicy) ...[
          if (_sendUnconfirmed && _canSend)
            Semantics(
              liveRegion: true,
              child: TextButton(
                onPressed: _isSending ? null : _sendMessage,
                child: Text(ar ? 'الإرسال مش مؤكد. جرّب تاني' : 'Delivery not confirmed. Try again'),
              ),
            ),
          ChatInputBar(
            booking: widget.booking,
            canSend: _canSend,
            messageController: _messageController,
            isSending: _isSending,
            onSendMessage: _sendMessage,
          ),
        ],
      ]),
    );
  }
}
