import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart' hide StoreProduct;

import 'store_service.dart';

class RevenueCatStoreService implements StoreService {
  RevenueCatStoreService({
    this.apiKey = const String.fromEnvironment('REVENUECAT_IOS_KEY'),
  });
  final String apiKey;
  final _changes = StreamController<Set<String>>.broadcast();
  final Map<String, Package> _packages = {};
  Future<void>? _initializing;
  bool _ready = false;
  bool _disposed = false;

  @override
  Stream<Set<String>> get ownershipChanges => _changes.stream;

  @override
  Future<void> initialize() {
    if (apiKey.trim().isEmpty ||
        defaultTargetPlatform != TargetPlatform.iOS ||
        kIsWeb) {
      return Future.error(const StoreUnavailable());
    }
    return _initializing ??= _configure();
  }

  Future<void> _configure() async {
    try {
      // appUserID は指定しない。SDK が発行する匿名IDを使う。
      await Purchases.configure(PurchasesConfiguration(apiKey));
      if (!_disposed) Purchases.addCustomerInfoUpdateListener(_onCustomerInfo);
      _ready = true;
    } on Object {
      _initializing = null;
      rethrow;
    }
  }

  Set<String> _owned(CustomerInfo info) =>
      ownedFromEntitlements(info.entitlements.active.keys);
  void _onCustomerInfo(CustomerInfo info) {
    if (!_disposed) _changes.add(_owned(info));
  }

  @override
  Future<Set<String>> getOwnedCharacters() async {
    await initialize();
    return _owned(await Purchases.getCustomerInfo());
  }

  @override
  Future<List<StoreProduct>> getProducts() async {
    await initialize();
    final offering = (await Purchases.getOfferings()).current;
    if (offering == null) throw const StoreUnavailable();
    _packages.clear();
    for (final package in offering.availablePackages) {
      final id = package.storeProduct.identifier;
      if ({
        ...friendIds.map((id) => '$productPrefix$id'),
        '${productPrefix}set',
      }.contains(id)) {
        _packages[id] = package;
      }
    }
    if (_packages.isEmpty) throw const StoreUnavailable();
    return [
      for (final entry in _packages.entries)
        StoreProduct(
          id: entry.key,
          displayPrice: entry.value.storeProduct.priceString,
        ),
    ];
  }

  @override
  Future<StorePurchaseResult> purchase(String productId) async {
    await initialize();
    final package = _packages[productId];
    if (package == null) throw const StoreUnavailable();
    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
      final owned = _owned(result.customerInfo);
      _onCustomerInfo(result.customerInfo);
      return StorePurchaseResult(StorePurchaseStatus.purchased, owned);
    } on PlatformException catch (error) {
      final code = int.tryParse(error.code);
      if (code == PurchasesErrorCode.purchaseCancelledError.index) {
        return const StorePurchaseResult(StorePurchaseStatus.cancelled, {});
      }
      if (code == PurchasesErrorCode.paymentPendingError.index) {
        return const StorePurchaseResult(StorePurchaseStatus.pending, {});
      }
      rethrow;
    }
  }

  @override
  Future<Set<String>> restorePurchases() async {
    await initialize();
    final info = await Purchases.restorePurchases();
    _onCustomerInfo(info);
    return _owned(info);
  }

  @override
  void dispose() {
    _disposed = true;
    if (_ready) Purchases.removeCustomerInfoUpdateListener(_onCustomerInfo);
    _changes.close();
  }
}
