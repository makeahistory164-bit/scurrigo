import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/legal/privacy_policy_text.dart';

void main() {
  test('アプリ内プライバシーポリシー本文はdocsのMarkdownと一致する', () {
    final source = File('../docs/privacy-policy.md').readAsStringSync();

    expect(privacyPolicyMarkdown, source);
  });
}
