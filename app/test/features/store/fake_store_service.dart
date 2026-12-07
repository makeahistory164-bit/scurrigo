import 'dart:async';

import 'package:scurrigo/features/store/store_service.dart';

class FakeStoreService implements StoreService {
  final changes = StreamController<Set<String>>.broadcast(sync: true);
  Set<String> owned = {'hamster'};
  bool fail = false;
  int purchaseCount = 0;
  StorePurchaseStatus outcome = StorePurchaseStatus.purchased;
  Completer<List<StoreProduct>>? productsCompleter;
  @override
  Stream<Set<String>> get ownershipChanges => changes.stream;
  @override
  Future<void> initialize() async {
    if (fail) throw const StoreUnavailable();
  }

  @override
  Future<Set<String>> getOwnedCharacters() async => owned;
  @override
  Future<List<StoreProduct>> getProducts() async => productsCompleter == null
      ? [
          for (final id in [...friendIds, 'set'])
            StoreProduct(id: '$productPrefix$id', displayPrice: '価格:$id'),
        ]
      : productsCompleter!.future;
  @override
  Future<StorePurchaseResult> purchase(String productId) async {
    purchaseCount++;
    if (fail) throw const StoreUnavailable();
    if (outcome == StorePurchaseStatus.purchased) {
      owned = {
        ...owned,
        ...StoreProduct(id: productId, displayPrice: '').characterIds,
      };
      changes.add(owned);
    }
    return StorePurchaseResult(outcome, owned);
  }

  @override
  Future<Set<String>> restorePurchases() async {
    if (fail) throw const StoreUnavailable();
    return owned;
  }

  @override
  void dispose() {
    changes.close();
  }
}
