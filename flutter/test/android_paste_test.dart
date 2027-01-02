import 'package:flutter/services.dart';
import 'package:flutter_hbb/common/android_paste.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  final sent = <String>[];
  var allowed = true;
  String? clipboard;
  var revokeDuringRead = false;
  var reads = 0;

  setUp(() {
    sent.clear();
    allowed = true;
    revokeDuringRead = false;
    reads = 0;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      expect(call.method, 'Clipboard.getData');
      expect(call.arguments, 'text/plain');
      reads++;
      if (revokeDuringRead) allowed = false;
      return clipboard == null ? null : {'text': clipboard};
    });
  });
  tearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );

  Future<String?> paste() => pasteAndroidText(
    canSend: () => allowed,
    send: (text) async => sent.add(text),
  );

  test(
    'sends all paragraphs once and preserves whitespace and emoji',
    () async {
      clipboard = '  标题 🧑🏽‍💻\r\n\r\n${'汉字🙂abc\r\n' * 8000}结尾  ';
      expect(await paste(), isNull);
      expect(sent, [clipboard!.replaceAll('\r\n', '\n')]);
    },
  );

  test(
    'empty and oversized inputs fail without sending partial text',
    () async {
      for (final value in [null, '', '甲' * (androidPasteLimit + 1)]) {
        clipboard = value;
        expect(await paste(), isNotNull);
      }
      expect(sent, isEmpty);
    },
  );

  test(
    'view-only and permission loss during clipboard read block paste',
    () async {
      clipboard = '草稿';
      allowed = false;
      await paste();
      expect(reads, 0);
      allowed = true;
      revokeDuringRead = true;
      await paste();
      expect(reads, 1);
      expect(sent, isEmpty);
    },
  );
}
