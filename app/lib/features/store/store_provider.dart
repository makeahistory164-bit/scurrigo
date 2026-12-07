import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repository/settings_repository.dart';
import '../run/run_session_controller.dart';
import 'revenuecat_store_service.dart';
import 'store_service.dart';

final storeServiceProvider = Provider<StoreService>((ref) {
  final service = RevenueCatStoreService();
  ref.onDispose(service.dispose);
  return service;
});

final characterChangesLockedProvider = Provider<bool>((ref) {
  final session = ref.watch(runSessionControllerProvider);
  return session.isActive ||
      session.isCountingDown ||
      session.status == RunSessionStatus.preparing;
});

final storeProvider = NotifierProvider<StoreController, StoreState>(
  StoreController.new,
);

class StoreState {
  const StoreState({
    this.owned = const {'hamster'},
    this.products = const [],
    this.loading = true,
    this.failed = false,
    this.busy = false,
  });
  final Set<String> owned;
  final List<StoreProduct> products;
  final bool loading;
  final bool failed;
  final bool busy;
}

class StoreController extends Notifier<StoreState> {
  late StoreService _service;
  bool _disposed = false;
  Future<void>? _refreshing;

  @override
  StoreState build() {
    _service = ref.watch(storeServiceProvider);
    _disposed = false;
    final subscription = _service.ownershipChanges.listen(
      _updateOwned,
      onError: (Object _) {},
    );
    ref.onDispose(() {
      _disposed = true;
      subscription.cancel();
    });
    Future.microtask(refresh);
    return const StoreState();
  }

  void _updateOwned(Set<String> owned) {
    if (_disposed) return;
    state = StoreState(
      owned: ownedFromEntitlements(owned),
      products: state.products,
      loading: state.loading,
      failed: state.failed,
      busy: state.busy,
    );
  }

  Future<void> refresh() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);
  Future<void> _refresh() async {
    if (_disposed || state.busy) return;
    state = StoreState(owned: state.owned, products: state.products);
    try {
      await _service.initialize();
      _updateOwned(await _service.getOwnedCharacters());
      final products = await _service.getProducts();
      if (!_disposed) {
        state = StoreState(
          owned: state.owned,
          products: products,
          loading: false,
        );
      }
    } on Object {
      if (!_disposed) {
        state = StoreState(
          owned: state.owned,
          products: state.products,
          loading: false,
          failed: true,
        );
      }
    }
  }

  Future<StorePurchaseResult?> purchase(StoreProduct product) async {
    if (state.busy || ref.read(characterChangesLockedProvider)) return null;
    // 二重払いを、表示だけでなく購入直前にも防ぐ。
    if (product.isSet && !shouldShowFriendSet(state.owned) ||
        !product.isSet && state.owned.contains(product.characterIds.single)) {
      return null;
    }
    state = StoreState(
      owned: state.owned,
      products: state.products,
      loading: false,
      busy: true,
    );
    try {
      final result = await _service.purchase(product.id);
      if (result.status == StorePurchaseStatus.purchased) {
        _updateOwned(result.owned);
      }
      return result;
    } finally {
      if (!_disposed) {
        state = StoreState(
          owned: state.owned,
          products: state.products,
          loading: false,
          failed: state.failed,
        );
      }
    }
  }

  Future<bool> restore() async {
    if (state.busy || ref.read(characterChangesLockedProvider)) return false;
    state = StoreState(
      owned: state.owned,
      products: state.products,
      loading: false,
      busy: true,
    );
    try {
      final owned = await _service.restorePurchases();
      _updateOwned(owned);
      return friendIds.any(owned.contains);
    } finally {
      if (!_disposed) {
        state = StoreState(
          owned: state.owned,
          products: state.products,
          loading: false,
          failed: state.failed,
        );
      }
    }
  }

  Future<void> select(String id) async {
    if (ref.read(characterChangesLockedProvider) || !state.owned.contains(id)) {
      return;
    }
    await ref.read(settingsRepositoryProvider).selectCharacter(id);
  }
}
