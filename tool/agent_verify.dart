import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_core/flutter_core.dart';

import '../example/lib/main.dart';

/// Headless AgentDriver verification suite (with CoreText Retina 2x rendering):
/// - Verifies Chinese default localization + live EN toggle
/// - Verifies header SearchField does NOT interrupt focus/page until Enter
/// - Verifies 3-layer Native & Liquid Glass + Accent Color + WebView overlays
/// - Verifies IME composing + CJK commit + copy/paste + Native NSMenu
/// - Runs layout audit on every screen (target: 0 issues)
void main(List<String> args) {
  final String outDir = args.isNotEmpty
      ? args.first
      : '${Directory.systemTemp.path}/flutter_core_headless';
  Directory(outDir).createSync(recursive: true);

  final AgentDriver driver = AgentDriver.launch(
    const GalleryApp(),
    windowSize: const Size(1180, 700),
    pixelRatio: 2.0,
  );
  print(
    'Backend: ${driver.backend.name} '
    '(nativeFonts=${driver.backend.usesNativeFonts}, scale=2.0x)',
  );

  int totalIssues = 0;
  void checkPage(String name) {
    final List<LayoutAuditIssue> issues = driver.audit();
    print(
      '[$name] semantics=${driver.semantics().length} auditIssues=${issues.length}',
    );
    for (final LayoutAuditIssue issue in issues) {
      print('  $issue');
      totalIssues += 1;
    }
    driver.capturePng('$outDir/$name.png');
  }

  try {
    // 0. ShapeMorph streak regression check
    final ShapeMorph testMorph = ShapeMorph(
      MaterialShapes.sunny,
      MaterialShapes.puffyDiamond,
    );
    int leakedEdgePixels = 0;
    for (int step = 1; step < 12; step += 1) {
      final Uint8List mask = testMorph
          .toPolygon(step / 12.0)
          .rasterize(120, 120, padding: 2.0);
      for (int y = 0; y < 120; y += 1) {
        if (mask[y * 120 + 119] > 0) leakedEdgePixels += 1;
      }
    }
    print(
      '  ShapeMorph streak check (sunny->puffyDiamond): leakedRightEdgePixels=$leakedEdgePixels',
    );

    // 1. Overview (Chinese default)
    driver.pump(const Duration(milliseconds: 64));
    checkPage('01_overview_zh');

    // Verify typing in SearchField does NOT jump away from Overview until Enter!
    driver.tap('搜索组件，回车直达');
    driver.typeText('progress');
    driver.pump(const Duration(milliseconds: 32));
    final bool stillOnOverview = driver.find('35 种图形') != null;
    driver.sendTextCommand('insertNewline');
    driver.pump(const Duration(milliseconds: 64));
    final bool jumpedOnEnter = driver.find('Progress indicators') != null;
    print(
      '  Search focus guard: stayedWhileTyping=$stillOnOverview jumpedOnEnter=$jumpedOnEnter',
    );
    driver.tap('Progress indicators');
    driver.pump(const Duration(milliseconds: 96));
    checkPage('02d_progress_indicators');
    driver.tap('Clear search');
    driver.pump(const Duration(milliseconds: 32));

    // 2. Components scrolled + Split button detail
    driver.tap('全部组件');
    driver.pump(const Duration(milliseconds: 64));
    driver.backend.emit(
      PlatformEvent(
        window: driver.windowId,
        type: PlatformEventType.scroll,
        x: 650,
        y: 350,
        deltaY: -180,
      ),
    );
    driver.pump(const Duration(milliseconds: 64));
    checkPage('02_components_scrolled');

    driver.tap('Split button');
    driver.pump(const Duration(milliseconds: 64));
    driver.tap('Export menu');
    driver.pump(const Duration(milliseconds: 120));
    driver.tap('Copy Split button · Usage');
    driver.tap('M3 Spec');
    driver.pump(const Duration(milliseconds: 32));
    checkPage('02b_split_button');

    // 2e. Text fields + IME composing / commit / copy-paste
    driver.tap('搜索组件，回车直达');
    driver.typeText('text');
    driver.tap('Text fields');
    driver.pump(const Duration(milliseconds: 64));
    driver.tap('Clear search');
    driver.pump(const Duration(milliseconds: 32));
    driver.tap('Outlined field');
    driver.pump(const Duration(milliseconds: 32));
    driver.sendTextCommand('selectAll');
    driver.setImeMarkedText("ni'hao", selStart: 0, selLength: 6);
    driver.pump(const Duration(milliseconds: 32));
    checkPage('02e_text_field_ime_composing');
    driver.commitImeText('你好世界');
    driver.sendTextCommand('selectAll');
    driver.sendTextCommand('copy');
    driver.sendTextCommand('moveToEndOfLine');
    driver.commitImeText(' · ');
    driver.sendTextCommand('paste');
    driver.pump(const Duration(milliseconds: 32));
    checkPage('02f_text_field_ime_committed');

    // 3. Color, Typography, Shapes, Slivers
    driver.tap('色彩');
    driver.pump(const Duration(milliseconds: 64));
    checkPage('03_color');

    driver.tap('排版');
    driver.pump(const Duration(milliseconds: 64));
    checkPage('04_typography');

    driver.tap('图形');
    driver.pump(const Duration(milliseconds: 64));
    driver.tap('arch');
    driver.pump(const Duration(milliseconds: 300));
    checkPage('05_shapes');

    driver.tap('滚动');
    driver.pump(const Duration(milliseconds: 64));
    checkPage('07_slivers_top');
    driver.tap('网格');
    driver.pumpAndSettle();
    checkPage('07b_slivers_scrolled');

    // 4. Native & Liquid Glass styles + Accent color + WebView Overlays
    driver.tap('原生');
    driver.pump(const Duration(milliseconds: 64));
    driver.tap('Teal');
    driver.pump(const Duration(milliseconds: 64));
    print(
      '  App accent synced: 0x${driver.backend.accentColorArgb.toRadixString(16).toUpperCase()}',
    );
    checkPage('08_native_webview_zh');
    driver.tap('叠加菜单');
    driver.pump(const Duration(milliseconds: 64));
    checkPage('08b_native_overlay_menu');
    driver.tap('叠加弹窗');
    driver.pump(const Duration(milliseconds: 64));
    checkPage('08c_native_overlay_dialog');
    driver.tap('关闭');
    driver.pump(const Duration(milliseconds: 32));

    // 5. Window & Native NSMenu (Chinese)
    driver.tap('窗口');
    driver.pump(const Duration(milliseconds: 64));
    driver.tap('弹出原生菜单');
    driver.pump(const Duration(milliseconds: 32));
    final int menuItems = driver.backend.lastNativeMenu?.items.length ?? 0;
    driver.backend.lastNativeMenu?.select('copy_metrics');
    driver.pump(const Duration(milliseconds: 32));
    print('  Native menu items=$menuItems clipboard="${driver.backend.clipboardText}"');
    checkPage('06_window_zh');

    // 6. Verify System Menu Bar & Language dropdown menu -> switch to English!
    final int appMenuSections = driver.backend.lastAppMenu.length;
    driver.tap('语言选择');
    driver.pump(const Duration(milliseconds: 32));
    driver.backend.lastNativeMenu?.select('en');
    driver.pump(const Duration(milliseconds: 64));
    driver.backend.triggerAppMenu('nav:overview');
    driver.pump(const Duration(milliseconds: 64));
    print(
      '  System menu bar sections=$appMenuSections '
      'titles=${driver.backend.lastAppMenu.map((NativeMenuSection s) => s.title).toList()}',
    );
    checkPage('09_overview_en');

    print('\nHeadless verification complete. Screenshots written to: $outDir');
    if (totalIssues > 0) {
      print('Audit reported $totalIssues issue(s).');
    } else {
      print('All pages passed with 0 layout audit issues!');
    }
  } finally {
    driver.dispose();
  }
}
