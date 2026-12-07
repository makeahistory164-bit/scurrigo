/// Store SDK を画面・Provider から隔離する境界。所持は entitlement のみから解決する。
abstract class StoreService {
  Stream<Set<String>> get ownershipChanges;
  Future<void> initialize();
  Future<Set<String>> getOwnedCharacters();
  Future<List<StoreProduct>> getProducts();
  Future<StorePurchaseResult> purchase(String productId);
  Future<Set<String>> restorePurchases();
  void dispose();
}

const friendIds = {'squirrel', 'hedgehog', 'guineapig'};
const productPrefix = 'com.scurrigo.scurrigo.friend.';

Set<String> ownedFromEntitlements(Iterable<String> active) => {
  'hamster',
  ...active.where(friendIds.contains),
};

bool shouldShowFriendSet(Set<String> owned) => !friendIds.any(owned.contains);

class StoreProduct {
  const StoreProduct({required this.id, required this.displayPrice});
  final String id;
  final String displayPrice;
  bool get isSet => id == '${productPrefix}set';
  List<String> get characterIds =>
      isSet ? friendIds.toList() : [id.substring(productPrefix.length)];
}

enum StorePurchaseStatus { purchased, cancelled, pending }

class StorePurchaseResult {
  const StorePurchaseResult(this.status, this.owned);
  final StorePurchaseStatus status;
  final Set<String> owned;
}

class StoreUnavailable implements Exception {
  const StoreUnavailable();
}
