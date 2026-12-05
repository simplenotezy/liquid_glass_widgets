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

  testWidgets(
      'mid-morph one search icon rides the field\'s leading edge, and the '
      'selected tab\'s icon glides on its own into the circle the tabs fold to',
      (tester) async {
    final morph = ValueNotifier<double?>(null);
    addTearDown(morph.dispose);
    await tester.pumpWidget(createTestApp(
      child: GlassTabBar.searchable(
        tabs: _tabs,
        selectedIndex: 2,
        onTabSelected: (_) {},
        maskingQuality: MaskingQuality.off,
        isSearchActive: true,
        searchMorph: morph,
        searchConfig: GlassSearchBarConfig(
          onSearchToggle: (_) {},
          expandWhenActive: true,
          autoFocusOnExpand: false,
        ),
      ),
    ));
    morph.value = 0;
    await tester.pump();
    final search = find.byIcon(CupertinoIcons.search);
    final saved = find.byIcon(CupertinoIcons.bookmark);
    // The selected tab's own icon, measured before it leaves.
    final restingSaved = tester.getCenter(saved.first);

    for (final at in [0.3, 0.6, 0.8]) {
      morph.value = at;
      await tester.pump();
      // One search icon, between the pill's centre, where the circle has
      // it, and its place in the field.
      expect(search, findsOneWidget);
      final pill = tester.getRect(find.byType(SearchPill));
      final x = tester.getCenter(search).dx;
      expect(x, greaterThanOrEqualTo(pill.left + pill.height / 2 - 0.5));
      expect(x, lessThanOrEqualTo(pill.center.dx + 0.5));
      // The selected tab's icon, drawn once where it shows.
      final shown = saved.evaluate().where((e) {
        final opacity = e.findAncestorWidgetOfExactType<Opacity>();
        return opacity == null || opacity.opacity > 0;
      });
      expect(shown, hasLength(1), reason: 'at $at');
    }

    // Open, it has settled a pill's height from the field's left edge.
    morph.value = 1;
    await tester.pump();
    final open = tester.getRect(find.byType(SearchPill));
    expect(
        tester.getCenter(search).dx, closeTo(open.left + open.height / 2, 0.5));

    // On its way it has left the tabs for the bar's middle line.
    morph.value = 0.8;
    await tester.pump();
    // Drawn after the tabs, over them.
    final travelling = tester.getCenter(saved.last);
    final bar = tester.getRect(find.byType(SearchableTabIndicator));
    expect(travelling.dy, greaterThan(restingSaved.dy));
    expect(travelling.dy, lessThanOrEqualTo(bar.center.dy + 0.5));
  });

  for (final seenOpen in [true, false]) {
    testWidgets(
        'back from the search the selected tab\'s icon is drawn once all the '
        'way, from the circle to its tab${seenOpen ? '' : ', the tabs never seen open'}',
        (tester) async {
      final morph = ValueNotifier<double?>(null);
      addTearDown(morph.dispose);
      var active = !seenOpen;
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
      final saved = find.byIcon(CupertinoIcons.bookmark);
      Offset? resting;
      if (seenOpen) {
        resting = tester.getCenter(saved.first);
        rebuild(() => active = true);
        await tester.pumpAndSettle();
      }

      Offset? last;
      for (var step = 100; step >= 0; step--) {
        final at = step / 100;
        morph.value = at;
        await tester.pump();
        final shown = saved.evaluate().where((e) {
          final opacity = e.findAncestorWidgetOfExactType<Opacity>();
          return opacity == null || opacity.opacity > 0;
        }).toList();
        expect(shown, isNotEmpty, reason: 'at $at');
        // Past the fold the circle's own icon shares the travelling one's
        // place; before it only the travelling one shows.
        if (at < 0.9) expect(shown, hasLength(1), reason: 'at $at');
        final here = tester.getCenter(saved.last);
        if (last != null) {
          // No jump: each step moves it a little at most.
          expect((here - last).distance, lessThan(8), reason: 'at $at');
        }
        last = here;
      }
      if (resting != null) {
        expect(last!.dy, closeTo(resting.dy, 0.5));
      }
    });
  }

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
