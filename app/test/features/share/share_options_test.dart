import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/features/share/share_options.dart';

void main() {
  test('既定値はPrivacy ONで、獲得バッジがあるときだけバッジON', () {
    final withBadge = ShareOptions.initial(hasEarnedBadges: true);
    final withoutBadge = ShareOptions.initial(hasEarnedBadges: false);

    expect(withBadge.privacyShare, isTrue);
    expect(withBadge.showBadge, isTrue);
    expect(withoutBadge.privacyShare, isTrue);
    expect(withoutBadge.showBadge, isFalse);
    expect(withBadge.background, ShareBackground.standard);
    expect(withBadge.layout, ShareLayout.metrics);
  });
}
