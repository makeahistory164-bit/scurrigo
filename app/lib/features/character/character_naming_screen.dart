import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repository/settings_repository.dart';
import '../../ui/scurrigo_widgets.dart';
import '../../ui/theme.dart';
import 'character.dart';
import 'character_view.dart';

/// 初回起動の1ステップ目。いっしょに走るハムスターに名前をつける。
///
/// 保存すると character_names の hamster 行が埋まり、OnboardingGate が
/// 次の位置情報の説明へ自動で切り替える。
class CharacterNamingScreen extends ConsumerStatefulWidget {
  const CharacterNamingScreen({super.key});

  @override
  ConsumerState<CharacterNamingScreen> createState() =>
      _CharacterNamingScreenState();
}

class _CharacterNamingScreenState extends ConsumerState<CharacterNamingScreen> {
  final _controller = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: c.sky,
      body: SafeArea(
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  scurrigoGutter + 4,
                  24,
                  scurrigoGutter + 4,
                  16,
                ),
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _controller,
                  builder: (context, value, _) {
                    final name = value.text.trim();
                    final canSave =
                        CharacterName.isValid(value.text) && !_saving;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          '1 / 2',
                          textAlign: TextAlign.center,
                          style: textTheme.labelMedium,
                        ),
                        const SizedBox(height: 16),
                        Center(child: _NamePreview(name: name)),
                        const SizedBox(height: 24),
                        Semantics(
                          header: true,
                          child: Text(
                            'はじめまして！',
                            textAlign: TextAlign.center,
                            style: textTheme.headlineMedium,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'いっしょに走るハムスターに\n名前をつけてください。',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyLarge?.copyWith(color: c.muted),
                        ),
                        const SizedBox(height: 24),
                        CharacterNameForm(
                          controller: _controller,
                          autofocus: true,
                          onSubmitted: canSave ? _save : null,
                        ),
                        const Spacer(),
                        const SizedBox(height: 24),
                        ScurrigoPrimaryButton(
                          label: name.isEmpty ? '名前をつける' : '「$name」にする',
                          tone: ScurrigoButtonTone.leaf,
                          loading: _saving,
                          onPressed: canSave ? _save : null,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'あとから設定で変えられます',
                          textAlign: TextAlign.center,
                          style: textTheme.bodySmall,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!CharacterName.isValid(_controller.text) || _saving) {
      return;
    }
    setState(() => _saving = true);
    HapticFeedback.lightImpact();
    try {
      await ref
          .read(settingsRepositoryProvider)
          .setCharacterName(_controller.text);
    } on Object {
      if (mounted) {
        setState(() => _saving = false);
        await showScurrigoAlert<void>(
          context: context,
          title: '名前を保存できませんでした',
          message: 'もう一度試してください。',
          actions: const [
            ScurrigoAlertAction(label: 'OK', value: null, isDefault: true),
          ],
        );
      }
    }
  }
}

/// 設定から名前を変える画面。
class CharacterRenameScreen extends ConsumerStatefulWidget {
  const CharacterRenameScreen({
    super.key,
    this.characterId,
    this.allowSkip = false,
  });
  final String? characterId;
  final bool allowSkip;

  @override
  ConsumerState<CharacterRenameScreen> createState() =>
      _CharacterRenameScreenState();
}

class _CharacterRenameScreenState extends ConsumerState<CharacterRenameScreen> {
  late final TextEditingController _controller;
  late final String _characterId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _characterId = widget.characterId ?? ref.read(selectedCharacterProvider).id;
    _controller = TextEditingController(
      text: ref.read(characterNamesProvider).valueOrNull?[_characterId] ?? '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _controller,
      builder: (context, value, _) {
        final canSave = CharacterName.isValid(value.text) && !_saving;
        return Scaffold(
          backgroundColor: c.sky,
          appBar: AppBar(
            title: Text(
              widget.characterId == null
                  ? '名前'
                  : '${CharacterCatalog.byId(widget.characterId).name}の名前',
            ),
            actions: [
              if (widget.allowSkip)
                ScurrigoTextButton(
                  label: 'スキップ',
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                ),
              ScurrigoTextButton(
                label: '保存',
                onPressed: canSave ? _save : null,
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: SafeArea(
            top: false,
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(
                scurrigoGutter,
                16,
                scurrigoGutter,
                24,
              ),
              children: [
                Center(
                  child: _NamePreview(
                    name: value.text.trim(),
                    characterId: _characterId,
                  ),
                ),
                const SizedBox(height: 24),
                CharacterNameForm(
                  controller: _controller,
                  characterId: _characterId,
                  autofocus: true,
                  onSubmitted: canSave ? _save : null,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _save() async {
    if (!CharacterName.isValid(_controller.text) || _saving) {
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(settingsRepositoryProvider)
          .setCharacterName(_controller.text, characterId: _characterId);
      if (mounted) Navigator.of(context).pop();
    } on Object {
      if (mounted) {
        setState(() => _saving = false);
        await showScurrigoAlert<void>(
          context: context,
          title: '名前を保存できませんでした',
          message: 'もう一度試してください。',
          actions: const [
            ScurrigoAlertAction(label: 'OK', value: null, isDefault: true),
          ],
        );
      }
    }
  }
}

/// 名前の入力欄と候補。初回と設定の両方で使う。
class CharacterNameForm extends StatelessWidget {
  const CharacterNameForm({
    super.key,
    required this.controller,
    this.characterId = 'hamster',
    this.autofocus = false,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String characterId;
  final bool autofocus;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ScurrigoSectionLabel(
          'なまえ',
          trailing: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) => Text(
              '${value.text.characters.length} / ${CharacterName.maxLength}',
              style: textTheme.labelSmall?.copyWith(letterSpacing: 0.4),
            ),
          ),
        ),
        CupertinoTextField(
          controller: controller,
          autofocus: autofocus,
          // 日本語入力の変換中は切り詰めない（iOS の既定の挙動に任せる）。
          maxLength: CharacterName.maxLength,
          placeholder: '例：${CharacterName.forCharacter(characterId).first}',
          placeholderStyle: textTheme.titleLarge?.copyWith(
            color: c.muted.withValues(alpha: 0.6),
            fontWeight: FontWeight.w600,
          ),
          style: textTheme.titleLarge,
          cursorColor: c.leaf,
          clearButtonMode: OverlayVisibilityMode.editing,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => onSubmitted?.call(),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: c.panel,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: c.rule, width: 1.5),
          ),
        ),
        const SizedBox(height: 20),
        const ScurrigoSectionLabel('思いつかないときは'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final suggestion in CharacterName.forCharacter(characterId))
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, _) => ScurrigoChip(
                  label: suggestion,
                  selected: value.text.trim() == suggestion,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    controller.value = TextEditingValue(
                      text: suggestion,
                      selection: TextSelection.collapsed(
                        offset: suggestion.length,
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// 草地に立つハムスターと、入力中の名前の札。
class _NamePreview extends StatelessWidget {
  const _NamePreview({required this.name, this.characterId});
  final String? characterId;

  final String name;

  @override
  Widget build(BuildContext context) {
    final c = ScurrigoColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    return ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedOpacity(
            duration: const Duration(milliseconds: 150),
            opacity: name.isEmpty ? 0.45 : 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.panel,
                borderRadius: BorderRadius.circular(999),
                boxShadow: [scurrigoSoftShadow(c)],
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                child: Text(
                  name.isEmpty ? '？？？' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: SizedBox(
              width: 132,
              height: 120,
              child: Stack(
                children: [
                  Positioned.fill(child: ColoredBox(color: c.grass)),
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: GrassBand(height: 40, showFlowers: false),
                  ),
                  Center(
                    child: CharacterFront(size: 92, characterId: characterId),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
