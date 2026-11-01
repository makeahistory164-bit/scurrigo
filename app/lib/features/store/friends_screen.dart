import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../character/character.dart';
import '../character/character_naming_screen.dart';
import '../character/character_view.dart';
import 'store_provider.dart';
import 'store_service.dart';

const storeFailureMessage = '通信できる場所でもう一度お試しください';

Future<void> openFriends(BuildContext context, WidgetRef ref) async {
  if (ref.read(characterChangesLockedProvider)) return;
  await Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const FriendsScreen()));
}

class FriendsScreen extends ConsumerWidget {
  const FriendsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(storeProvider);
    final locked = ref.watch(characterChangesLockedProvider);
    final selected = ref.watch(selectedCharacterProvider);
    final products = {
      for (final product in state.products) product.id: product,
    };
    return Scaffold(
      appBar: AppBar(title: const Text('なかま')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (locked) const Text('RUN中はなかまを変更できません'),
                  if (state.failed) ...[
                    const Text(storeFailureMessage),
                    TextButton(
                      onPressed: state.busy
                          ? null
                          : () => ref.read(storeProvider.notifier).refresh(),
                      child: const Text('もう一度試す'),
                    ),
                  ],
                  for (final character in CharacterCatalog.all)
                    Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        leading: CharacterFront(
                          characterId: character.id,
                          size: 56,
                        ),
                        title: Text(
                          state.owned.contains(character.id)
                              ? ref.watch(
                                  characterNameForProvider(character.id),
                                )
                              : character.name,
                        ),
                        subtitle: state.owned.contains(character.id)
                            ? Text(
                                selected.id == character.id
                                    ? '選択中'
                                    : character.name,
                              )
                            : state.loading
                            ? const LinearProgressIndicator()
                            : Text(
                                products['$productPrefix${character.id}']
                                        ?.displayPrice ??
                                    '価格を取得できません',
                              ),
                        onTap: locked || state.busy
                            ? null
                            : () async {
                                if (state.owned.contains(character.id)) {
                                  try {
                                    await ref
                                        .read(storeProvider.notifier)
                                        .select(character.id);
                                  } on Object {
                                    if (context.mounted) {
                                      _message(context, '選択を保存できませんでした');
                                    }
                                  }
                                } else {
                                  final product =
                                      products['$productPrefix${character.id}'];
                                  if (product != null && !state.failed) {
                                    await Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => FriendPurchaseScreen(
                                          product: product,
                                        ),
                                      ),
                                    );
                                  }
                                }
                              },
                      ),
                    ),
                  if (shouldShowFriendSet(state.owned))
                    Card(
                      child: ListTile(
                        title: const Text('3匹セット'),
                        subtitle: state.loading
                            ? const LinearProgressIndicator()
                            : Text(
                                products['${productPrefix}set']?.displayPrice ??
                                    '価格を取得できません',
                              ),
                        onTap:
                            locked ||
                                state.busy ||
                                state.failed ||
                                products['${productPrefix}set'] == null
                            ? null
                            : () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => FriendPurchaseScreen(
                                    product: products['${productPrefix}set']!,
                                  ),
                                ),
                              ),
                      ),
                    ),
                ],
              ),
            ),
            TextButton(
              onPressed: state.busy || locked
                  ? null
                  : () async {
                      try {
                        final restored = await ref
                            .read(storeProvider.notifier)
                            .restore();
                        if (context.mounted) {
                          _message(
                            context,
                            restored ? '購入を復元しました' : '復元できる購入はありませんでした',
                          );
                        }
                      } on Object {
                        if (context.mounted) {
                          _message(context, storeFailureMessage);
                        }
                      }
                    },
              child: const Text('購入を復元'),
            ),
          ],
        ),
      ),
    );
  }
}

void _message(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));

class FriendPurchaseScreen extends ConsumerStatefulWidget {
  const FriendPurchaseScreen({super.key, required this.product});
  final StoreProduct product;
  @override
  ConsumerState<FriendPurchaseScreen> createState() =>
      _FriendPurchaseScreenState();
}

class _FriendPurchaseScreenState extends ConsumerState<FriendPurchaseScreen> {
  Timer? _timer;
  int _frame = 0;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 125), (_) {
      if (mounted) setState(() => _frame++);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(storeProvider);
    final locked = ref.watch(characterChangesLockedProvider);
    return PopScope(
      canPop: !state.busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.product.isSet
                ? '3匹セット'
                : CharacterCatalog.byId(widget.product.characterIds.single)
                      .name,
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              for (final id in widget.product.characterIds) ...[
                Center(child: CharacterFront(characterId: id, size: 140)),
                const SizedBox(height: 8),
                Center(
                  child: CharacterRunner(
                    characterId: id,
                    size: 88,
                    frame: MediaQuery.disableAnimationsOf(context) ? 0 : _frame,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed:
                    state.busy ||
                        locked ||
                        (widget.product.isSet &&
                            !shouldShowFriendSet(state.owned))
                    ? null
                    : _purchase,
                child: Text(
                  state.busy ? '購入中…' : '${widget.product.displayPrice}で購入',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _purchase() async {
    try {
      final result = await ref
          .read(storeProvider.notifier)
          .purchase(widget.product);
      if (!mounted || result == null) return;
      switch (result.status) {
        case StorePurchaseStatus.cancelled:
          Navigator.of(context).pop();
          return;
        case StorePurchaseStatus.pending:
          _message(context, '承認されると使えるようになります');
          return;
        case StorePurchaseStatus.purchased:
          final ids = widget.product.characterIds
              .where(result.owned.contains)
              .toList();
          if (ids.isEmpty) {
            _message(context, '承認されると使えるようになります');
            return;
          }
          for (final id in ids) {
            if (!mounted || ref.read(characterChangesLockedProvider)) return;
            await Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    CharacterRenameScreen(characterId: id, allowSkip: true),
              ),
            );
          }
          if (!mounted) return;
          await ref.read(storeProvider.notifier).select(ids.first);
          if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on Object {
      if (mounted) _message(context, storeFailureMessage);
    }
  }
}
