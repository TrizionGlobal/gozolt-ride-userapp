import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/socket_service.dart';
import '../../data/datasources/food_grocery_remote_datasource.dart';

enum FoodGroceryChatSender {
  customer,
  deliveryPartner,
}

class FoodGroceryChatMessage {
  const FoodGroceryChatMessage({
    required this.id,
    required this.orderId,
    required this.text,
    required this.sender,
    required this.sentAt,
  });

  final String id;
  final String orderId;
  final String text;
  final FoodGroceryChatSender sender;
  final DateTime sentAt;

  bool get isFromCustomer {
    return sender == FoodGroceryChatSender.customer;
  }
}

class FoodGroceryChatNotifier
    extends StateNotifier<List<FoodGroceryChatMessage>> {
  FoodGroceryChatNotifier({
    required this.orderId,
    required this.socketService,
    required this.datasource,
  }) : super(
          [
            FoodGroceryChatMessage(
              id: 'welcome-$orderId',
              orderId: orderId,
              text:
                  'Hello, I’m your GOZOLT delivery partner. You can message me about this delivery.',
              sender: FoodGroceryChatSender.deliveryPartner,
              sentAt: DateTime.now(),
            ),
          ],
        ) {
    _initSocket();
    loadHistory();
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) {
        loadHistory();
      }
    });
  }

  final String orderId;
  final UserSocketService socketService;
  final FoodGroceryRemoteDatasource datasource;
  StreamSubscription? _sub;
  Timer? _pollTimer;

  void _initSocket() {
    socketService.joinFoodGroceryOrder(orderId);
    _sub = socketService.onFoodGroceryChatMessage.listen((data) {
      final msgOrderId = data['orderId']?.toString();
      if (msgOrderId != orderId) return;

      final senderRole = data['senderRole']?.toString().toUpperCase();
      if (senderRole != 'USER') {
        final text = data['message']?.toString() ?? '';
        final msgId = data['id']?.toString() ??
            DateTime.now().microsecondsSinceEpoch.toString();
        if (text.trim().isNotEmpty && !state.any((m) => m.id == msgId)) {
          final message = FoodGroceryChatMessage(
            id: msgId,
            orderId: orderId,
            text: text.trim(),
            sender: FoodGroceryChatSender.deliveryPartner,
            sentAt: DateTime.tryParse(data['createdAt']?.toString() ?? '') ??
                DateTime.now(),
          );
          state = [...state, message];
        }
      }
    });
  }

  Future<void> loadHistory() async {
    try {
      final rawList = await datasource.getMessages(orderId);
      if (!mounted || rawList.isEmpty) return;

      final welcome = state.where((m) => m.id == 'welcome-$orderId').toList();
      final loaded = <FoodGroceryChatMessage>[];
      for (final raw in rawList) {
        final text =
            raw['message']?.toString() ?? raw['text']?.toString() ?? '';
        if (text.trim().isEmpty) continue;
        final senderRole = raw['senderRole']?.toString().toUpperCase();
        loaded.add(
          FoodGroceryChatMessage(
            id: raw['id']?.toString() ??
                'hist-${loaded.length}-${DateTime.now().millisecondsSinceEpoch}',
            orderId: orderId,
            text: text.trim(),
            sender: senderRole == 'USER'
                ? FoodGroceryChatSender.customer
                : FoodGroceryChatSender.deliveryPartner,
            sentAt: DateTime.tryParse(raw['createdAt']?.toString() ?? '') ??
                DateTime.now(),
          ),
        );
      }
      if (loaded.isEmpty) return;
      final existingIds = loaded.map((m) => m.id).toSet();
      final extras = state
          .where((m) =>
              m.id != 'welcome-$orderId' &&
              !existingIds.contains(m.id) &&
              !loaded.any((l) => l.sender == m.sender && l.text == m.text))
          .toList();
      state = [...welcome, ...loaded, ...extras];
    } catch (_) {}
  }

  void sendCustomerMessage(String text) {
    final trimmedText = text.trim();

    if (trimmedText.isEmpty) {
      return;
    }

    final message = FoodGroceryChatMessage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      orderId: orderId,
      text: trimmedText,
      sender: FoodGroceryChatSender.customer,
      sentAt: DateTime.now(),
    );

    state = [
      ...state,
      message,
    ];

    if (socketService.isConnected) {
      socketService.sendFoodGroceryChatMessage(orderId, trimmedText);
    } else {
      datasource.sendMessage(orderId, trimmedText).catchError((_) {
        return <String, dynamic>{};
      });
    }
  }

  void receiveTemporaryPartnerMessage(String text) {
    final trimmedText = text.trim();

    if (trimmedText.isEmpty) {
      return;
    }

    final message = FoodGroceryChatMessage(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      orderId: orderId,
      text: trimmedText,
      sender: FoodGroceryChatSender.deliveryPartner,
      sentAt: DateTime.now(),
    );

    state = [
      ...state,
      message,
    ];
  }

  void clear() {
    state = const [];
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _sub?.cancel();
    super.dispose();
  }
}

final foodGroceryChatProvider = StateNotifierProvider.family<
    FoodGroceryChatNotifier, List<FoodGroceryChatMessage>, String>(
  (ref, orderId) {
    final socket = ref.watch(socketServiceProvider);
    final datasource = ref.read(foodGroceryRemoteDatasourceProvider);
    return FoodGroceryChatNotifier(
      orderId: orderId,
      socketService: socket,
      datasource: datasource,
    );
  },
);
 