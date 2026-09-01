import 'package:flutter_test/flutter_test.dart';
import 'package:scurrigo/data/storage/run_thumbnail_generator.dart';

void main() {
  group('thumbnailFileNameOf', () {
    test('ファイル名はそのまま返す', () {
      expect(thumbnailFileNameOf('run-a.png'), 'run-a.png');
    });

    // 旧バージョンは絶対パスを保存していた。iOSはアプリ更新でデータコンテナの
    // パスが変わるため、その値は必ず無効になる。基底名だけを見て現在の
    // ディレクトリで解決できないと、更新のたびに全カードのサムネイルが消える。
    test('旧形式の絶対パスからファイル名を取り出す', () {
      const legacy =
          '/var/mobile/Containers/Data/Application/1C8D0E2D-C947-4F45-BE79-31AF5211C46B'
          '/Documents/run_thumbnails/65a4ced7b072d-2948cd79.png';
      expect(thumbnailFileNameOf(legacy), '65a4ced7b072d-2948cd79.png');
    });

    test('nullと空文字と末尾スラッシュはnullを返す', () {
      expect(thumbnailFileNameOf(null), isNull);
      expect(thumbnailFileNameOf(''), isNull);
      expect(thumbnailFileNameOf('/documents/run_thumbnails/'), isNull);
    });
  });
}
