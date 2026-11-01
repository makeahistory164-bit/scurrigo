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
                  if (state.failed ||
                      (!state.loading &&
                          (CharacterCatalog.all.any(
                                (character) =>
                                    !state.owned.contains(character.id) &&
                                    products['$productPrefix${character.id}'] ==
                                        null,
                              ) ||
                              (shouldShowFriendSet(state.owned) &&
                                  products['${productPrefix}set'] ==
                                      null)))) ...[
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
                                    : ref.watch(
                                            characterNameForProvider(
                                              character.id,
                                            ),
                                          ) ==
                                          character.name
                                    ? 'ー'
                                    : character.name,
                              )
                            : state.loading
                            ? const LinearProgressIndicator()
                            : const Text('まだ出会っていません'),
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
                        title: const Text('3匹ともお迎えする'),
                        subtitle: state.loading
                            ? const LinearProgressIndicator()
                            : null,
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
          child: Column(
            children: [
              Expanded(
                child: widget.product.isSet
                    ? _buildSetPreview(context)
                    : ListView(
                        padding: const EdgeInsets.all(24),
                        children: [
                          for (final id in widget.product.characterIds) ...[
                            Center(
                              child: CharacterFront(characterId: id, size: 140),
                            ),
                            const SizedBox(height: 8),
                            Center(
                              child: CharacterRunner(
                                characterId: id,
                                size: 88,
                                frame: MediaQuery.disableAnimationsOf(context)
                                    ? 0
                                    : _frame,
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FilledButton(
                      onPressed:
                          state.busy ||
                              locked ||
                              (widget.product.isSet &&
                                  !shouldShowFriendSet(state.owned))
                          ? null
                          : _purchase,
                      child: Text(
                        state.busy
                            ? 'お迎えしています…'
                            : widget.product.isSet
                            ? '3匹ともお迎えする'
                            : 'この子をお迎えする',
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.product.displayPrice,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSetPreview(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final characters = widget.product.characterIds
        .map(CharacterCatalog.byId)
        .toList();
    return Padding(
      padding: const EdgeInsets.all(24),
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (
                        var index = 0;
                        index < characters.length;
                        index++
                      ) ...[
                        if (index > 0) const SizedBox(width: 6),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              LayoutBuilder(
                                builder: (context, imageConstraints) =>
                                    Transform.translate(
                                      offset: Offset(
                                        0,
                                        disableAnimations
                                            ? 0
                                            : -imageConstraints.maxWidth *
                                                  0.03 *
                                                  _setBounceHeight(index),
                                      ),
                                      child: CharacterFront(
                                        characterId: characters[index].id,
                                        size: imageConstraints.maxWidth,
                                      ),
                                    ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                characters[index].name,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    '3匹がいっしょに、なかまになります',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  double _setBounceHeight(int index) {
    // 125 ms steps: repeat every 1.625 s, with a 250 ms stagger.
    final phase = (_frame - index * 2) % 13;
    return switch (phase) {
      1 || 3 => 0.5,
      2 => 1,
      _ => 0,
    };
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
