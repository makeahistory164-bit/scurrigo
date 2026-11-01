import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repository/settings_repository.dart';
import 'store_provider.dart';

/// 起動・復帰時の再取得と、返金による選択の解除を画面に依存させない。
class StoreLifecycle extends ConsumerStatefulWidget {
  const StoreLifecycle({super.key, required this.child});
  final Widget child;
  @override
  ConsumerState<StoreLifecycle> createState() => _StoreLifecycleState();
}

class _StoreLifecycleState extends ConsumerState<StoreLifecycle>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(ref.read(storeProvider.notifier).refresh());
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(storeProvider);
    final settings = ref.watch(appSettingsProvider).valueOrNull;
    if (settings != null &&
        !store.loading &&
        !store.owned.contains(settings.selectedCharacterId)) {
      final id = settings.selectedCharacterId;
      Future.microtask(() async {
        if (!mounted) return;
        final current = ref.read(appSettingsProvider).valueOrNull;
        if (current?.selectedCharacterId == id &&
            !ref.read(storeProvider).owned.contains(id)) {
          try {
            await ref
                .read(settingsRepositoryProvider)
                .selectCharacter('hamster');
          } on Object {
            /* 次回の状態更新で再試行 */
          }
        }
      });
    }
    return widget.child;
  }
}
