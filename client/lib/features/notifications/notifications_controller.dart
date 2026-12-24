import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'models/notification_item.dart';
import 'notifications_repository.dart';

class NotificationsState {
  final List<NotificationItem> items;
  final String? nextCursor;
  final bool loadingMore;
  const NotificationsState({
    this.items = const [],
    this.nextCursor,
    this.loadingMore = false,
  });

  int get unread => items.where((n) => !n.read).length;
}

class NotificationsController extends AsyncNotifier<NotificationsState> {
  @override
  Future<NotificationsState> build() async {
    final page = await ref.read(notificationsRepositoryProvider).list();
    return NotificationsState(items: page.data, nextCursor: page.nextCursor);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(build);
  }

  Future<void> loadMore() async {
    final s = state.valueOrNull;
    if (s == null || s.nextCursor == null || s.loadingMore) return;
    state = AsyncData(
      NotificationsState(
        items: s.items,
        nextCursor: s.nextCursor,
        loadingMore: true,
      ),
    );
    final page = await ref
        .read(notificationsRepositoryProvider)
        .list(cursor: s.nextCursor);
    state = AsyncData(
      NotificationsState(
        items: [...s.items, ...page.data],
        nextCursor: page.nextCursor,
      ),
    );
  }

  Future<void> markRead(String id) async {
    final s = state.valueOrNull;
    if (s == null) return;
    state = AsyncData(
      NotificationsState(
        items: [
          for (final n in s.items) n.id == id ? n.copyWith(read: true) : n,
        ],
        nextCursor: s.nextCursor,
      ),
    );
    await ref.read(notificationsRepositoryProvider).markRead(id);
  }

  Future<void> markAllRead() async {
    final s = state.valueOrNull;
    if (s == null) return;
    state = AsyncData(
      NotificationsState(
        items: [for (final n in s.items) n.copyWith(read: true)],
        nextCursor: s.nextCursor,
      ),
    );
    await ref.read(notificationsRepositoryProvider).markAllRead();
  }
}

final notificationsProvider =
    AsyncNotifierProvider<NotificationsController, NotificationsState>(
      NotificationsController.new,
    );
