import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/socket_service.dart';
import '../../../../core/providers/dio_provider.dart';
import '../../data/datasources/support_remote_datasource.dart';
import '../../data/models/create_ticket_request.dart';
import '../../data/models/support_ticket.dart';
import '../../data/models/ticket_reply.dart';

final supportRemoteDatasourceProvider =
    Provider<SupportRemoteDatasource>((ref) {
  return SupportRemoteDatasource(ref.read(dioProvider));
});

/// All user tickets (newest first).
final supportTicketsProvider =
    StateNotifierProvider<SupportTicketsNotifier, SupportTicketsState>((ref) {
  final ds = ref.read(supportRemoteDatasourceProvider);
  final socketService = ref.read(socketServiceProvider);
  return SupportTicketsNotifier(ds, socketService);
});

/// Single ticket detail with replies.
final ticketDetailProvider =
    FutureProvider.family<SupportTicket, String>((ref, ticketId) async {
  final ds = ref.read(supportRemoteDatasourceProvider);
  final socketService = ref.read(socketServiceProvider);

  final subStatus = socketService.onSupportTicketStatus.listen((event) {
    if (event['ticketId']?.toString() == ticketId) {
      ref.invalidateSelf();
    }
  });
  final subReply = socketService.onSupportTicketReply.listen((event) {
    if (event['ticketId']?.toString() == ticketId &&
        event['status']?.toString() == 'IN_PROGRESS') {
      ref.invalidateSelf();
    }
  });
  ref.onDispose(() {
    subStatus.cancel();
    subReply.cancel();
  });

  return ds.getTicketDetail(ticketId);
});

/// Manages ticket replies with optimistic updates and real-time socket sync.
final ticketRepliesProvider = StateNotifierProvider.family<
    TicketRepliesNotifier, List<TicketReply>, String>((ref, ticketId) {
  final ds = ref.read(supportRemoteDatasourceProvider);
  final socketService = ref.read(socketServiceProvider);
  final ticketAsync = ref.watch(ticketDetailProvider(ticketId));
  final initialReplies = ticketAsync.value?.replies ?? [];
  return TicketRepliesNotifier(ds, socketService, ticketId, initialReplies);
});

// ── Tickets List State ────────────────────────────────────
class SupportTicketsState {
  final List<SupportTicket> tickets;
  final bool isLoading;
  final String? error;

  const SupportTicketsState({
    this.tickets = const [],
    this.isLoading = false,
    this.error,
  });

  SupportTicketsState copyWith({
    List<SupportTicket>? tickets,
    bool? isLoading,
    String? error,
  }) {
    return SupportTicketsState(
      tickets: tickets ?? this.tickets,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class SupportTicketsNotifier extends StateNotifier<SupportTicketsState> {
  final SupportRemoteDatasource _ds;
  final UserSocketService _socketService;
  StreamSubscription<Map<String, dynamic>>? _statusSub;
  StreamSubscription<Map<String, dynamic>>? _replySub;

  SupportTicketsNotifier(this._ds, this._socketService)
      : super(const SupportTicketsState()) {
    load();
    _statusSub = _socketService.onSupportTicketStatus.listen((event) {
      final tid = event['ticketId']?.toString();
      final status = event['status']?.toString();
      if (tid == null || status == null) return;
      state = state.copyWith(
        tickets: state.tickets
            .map((t) => t.id == tid ? t.copyWith(status: status) : t)
            .toList(),
      );
    });
    _replySub = _socketService.onSupportTicketReply.listen((event) {
      final tid = event['ticketId']?.toString();
      if (tid == null) return;
      final status = event['status']?.toString();
      final rawReply = event['reply'];
      TicketReply? incoming;
      if (rawReply is Map) {
        incoming = TicketReply.fromJson(Map<String, dynamic>.from(rawReply));
      }
      state = state.copyWith(
        tickets: state.tickets.map((t) {
          if (t.id != tid) return t;
          final updatedReplies = (incoming != null &&
                  !t.replies.any((r) => r.id == incoming!.id))
              ? [...t.replies, incoming]
              : t.replies;
          return t.copyWith(
            status: status ?? t.status,
            replies: updatedReplies,
          );
        }).toList(),
      );
    });
  }

  @override
  void dispose() {
    _statusSub?.cancel();
    _replySub?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final tickets = await _ds.getTickets();
      state = SupportTicketsState(tickets: tickets);
    } catch (_) {
      state = const SupportTicketsState(tickets: [], isLoading: false);
    }
  }

  Future<SupportTicket?> createTicket(CreateTicketRequest request) async {
    try {
      final ticket = await _ds.createTicket(request);
      state = state.copyWith(tickets: [ticket, ...state.tickets]);
      return ticket;
    } catch (e) {
      return null;
    }
  }
}

// ── Ticket Replies Notifier ───────────────────────────────
class TicketRepliesNotifier extends StateNotifier<List<TicketReply>> {
  final SupportRemoteDatasource _ds;
  final UserSocketService _socketService;
  final String _ticketId;
  StreamSubscription<Map<String, dynamic>>? _replySub;

  TicketRepliesNotifier(
    this._ds,
    this._socketService,
    this._ticketId,
    List<TicketReply> initialReplies,
  ) : super(initialReplies) {
    _replySub = _socketService.onSupportTicketReply.listen((event) {
      if (event['ticketId']?.toString() != _ticketId) return;
      final rawReply = event['reply'];
      if (rawReply is! Map) return;
      final incoming =
          TicketReply.fromJson(Map<String, dynamic>.from(rawReply));
      if (state.any((r) => r.id == incoming.id)) return;
      state = [...state, incoming];
    });
  }

  @override
  void dispose() {
    _replySub?.cancel();
    super.dispose();
  }

  Future<void> sendReply(String message) async {
    final tempId = 'temp-${DateTime.now().millisecondsSinceEpoch}';
    final optimistic = TicketReply(
      id: tempId,
      authorId: 'dev-user',
      authorRole: 'USER',
      message: message,
      createdAt: DateTime.now().toIso8601String(),
      isSending: true,
    );

    state = [...state, optimistic];

    try {
      final reply = await _ds.replyToTicket(_ticketId, message);
      final filtered = state
          .where((r) => r.id != tempId && r.id != reply.id)
          .toList();
      state = [...filtered, reply];
    } catch (_) {
      state = state.map((r) {
        if (r.id == tempId) {
          return TicketReply(
            id: tempId,
            authorId: r.authorId,
            authorRole: r.authorRole,
            message: r.message,
            createdAt: r.createdAt,
            isFailed: true,
          );
        }
        return r;
      }).toList();
    }
  }
}
