// GlassTabBar.searchMorph: a host drives the bar between its tabs with the
// search circle (0) and the open field (1); let go (null), it springs on to
// where the search being active puts it.
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:liquid_glass_widgets/src/widgets/surfaces/tab_bar_searchable_internal.dart';

import '../../shared/test_helpers.dart';

final _tabs = [
  const GlassTab(label: 'Home', icon: Icon(CupertinoIcons.home)),
  const GlassTab(label: 'Following', icon: Icon(CupertinoIcons.person_2)),
  const GlassTab(label: 'Saved', icon: Icon(CupertinoIcons.bookmark)),
];

void main() {
  testWidgets(
      'the search pill widens with the morph, and springs on once let go',
      (tester) async {
    final morph = ValueNotifier<double?>(null);
    addTearDown(morph.dispose);
    var active = false;
    late StateSetter rebuild;
    await tester.pumpWidget(createTestApp(
      child: StatefulBuilder(builder: (context, setState) {
        rebuild = setState;
        return GlassTabBar.searchable(
          tabs: _tabs,
          selectedIndex: 2,
          onTabSelected: (_) {},
          maskingQuality: MaskingQuality.off,
          isSearchActive: active,
          searchMorph: morph,
          searchConfig: GlassSearchBarConfig(
            onSearchToggle: (_) {},
            expandWhenActive: true,
            autoFocusOnExpand: false,
          ),
        );
      }),
    ));
    await tester.pumpAndSettle();
    double searchW() => tester.getSize(find.byType(SearchPill)).width;
    final closed = searchW();
    final tabsW = tester.getSize(find.byType(SearchableTabIndicator)).width;
    final tabsLeft = tester.getTopLeft(find.byType(SearchableTabIndicator)).dx;

    // The open width, as the search opening by itself springs to it.
    rebuild(() => active = true);
    await tester.pumpAndSettle();
    final open = searchW();
    expect(open, greaterThan(closed * 2));
    rebuild(() => active = false);
    await tester.pumpAndSettle();
    expect(searchW(), closeTo(closed, 0.5));

    morph.value = 0;
    await tester.pump();
    expect(searchW(), closeTo(closed, 0.5));
    morph.value = 0.5;
    await tester.pump();
    expect(searchW(), closeTo((closed + open) / 2, 0.5));
    // At once, with no spring in between.
    morph.value = 0.75;
    await tester.pump();
    expect(searchW(), closeTo(closed + (open - closed) * 0.75, 0.5));

    // The host opens the search; the morph still places the pill.
    rebuild(() => active = true);
    await tester.pump();
    expect(searchW(), closeTo(closed + (open - closed) * 0.75, 0.5));

    // The tabs stay unfolded at their own width, slid off to the left, their
    // right edge just short of the search pill.
    final tabs = find.byType(SearchableTabIndicator);
    expect(tester.getSize(tabs).width, closeTo(tabsW, 0.5));
    expect(tester.getTopLeft(tabs).dx, lessThan(tabsLeft - 20));
    expect(
        tester.state<SearchableTabIndicatorState>(tabs).widget.isSearchActive,
        isFalse);
    // At its end they fold to the circle.
    morph.value = 1;
    await tester.pump();
    expect(tester.widget<SearchableTabIndicator>(tabs).isSearchActive, isTrue);
    morph.value = 0.75;
    await tester.pump();

    // Let go, it springs on from there to the open field.
    morph.value = null;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(searchW(), greaterThan(closed + (open - closed) * 0.7));
    expect(searchW(), lessThan(open));
    await tester.pumpAndSettle();
    expect(searchW(), closeTo(open, 0.5));
  });

  for (final keeps in [false, true]) {
    testWidgets(
        'dismissed, the words ${keeps ? 'stay' : 'are cleared'} with '
        'keepsTextOnDismiss $keeps', (tester) async {
      final words = TextEditingController(text: 'bo');
      addTearDown(words.dispose);
      var active = true;
      late StateSetter rebuild;
      await tester.pumpWidget(createTestApp(
        child: StatefulBuilder(builder: (context, setState) {
          rebuild = setState;
          return GlassTabBar.searchable(
            tabs: _tabs,
            selectedIndex: 0,
            onTabSelected: (_) {},
            maskingQuality: MaskingQuality.off,
            isSearchActive: active,
            searchConfig: GlassSearchBarConfig(
              onSearchToggle: (_) {},
              controller: words,
              expandWhenActive: true,
              keepsTextOnDismiss: keeps,
            ),
          );
        }),
      ));
      await tester.pumpAndSettle();
      rebuild(() => active = false);
      await tester.pumpAndSettle();
      expect(words.text, keeps ? 'bo' : '');
    });
  }
}
