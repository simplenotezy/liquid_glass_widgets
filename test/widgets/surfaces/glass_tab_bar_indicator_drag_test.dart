// GlassTabBar.indicatorDrag: a host (a page view's swipe) drags the indicator
// as a finger on the bar would, and lets it go onto the selected tab.
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:liquid_glass_widgets/src/widgets/surfaces/tab_bar_bottom_internal.dart';
import 'package:liquid_glass_widgets/src/widgets/surfaces/tab_bar_searchable_internal.dart';

import '../../shared/test_helpers.dart';

final _tabs = [
  const GlassTab(label: 'Home', icon: Icon(CupertinoIcons.home)),
  const GlassTab(label: 'Following', icon: Icon(CupertinoIcons.person_2)),
  const GlassTab(label: 'Saved', icon: Icon(CupertinoIcons.bookmark)),
];

void main() {
  for (final (name, bar) in [
    (
      'bottom',
      (ValueListenable<double?> drag, int selected) => GlassTabBar.bottom(
            tabs: _tabs,
            selectedIndex: selected,
            onTabSelected: (_) {},
            maskingQuality: MaskingQuality.off,
            indicatorDrag: drag,
          ),
    ),
    (
      'searchable',
      (ValueListenable<double?> drag, int selected) => GlassTabBar.searchable(
            tabs: _tabs,
            selectedIndex: selected,
            onTabSelected: (_) {},
            maskingQuality: MaskingQuality.off,
            searchConfig: GlassSearchBarConfig(onSearchToggle: (_) {}),
            indicatorDrag: drag,
          ),
    ),
  ]) {
    group('GlassTabBar.$name indicatorDrag', () {
      ({bool down, bool dragging, double align}) indicator(
          WidgetTester tester) {
        final state = tester
            .stateList(find.byWidgetPredicate(
                (w) => w is TabIndicator || w is SearchableTabIndicator))
            .single;
        return switch (state) {
          TabIndicatorState s => (
              down: s.tabIsDown,
              dragging: s.tabIsDragging,
              align: s.tabXAlign
            ),
          SearchableTabIndicatorState s => (
              down: s.tabIsDown,
              dragging: s.tabIsDragging,
              align: s.tabXAlign
            ),
          _ => throw StateError('no indicator'),
        };
      }

      testWidgets(
          'a position holds the indicator down over it; null lets it '
          'go onto the selected tab', (tester) async {
        final drag = ValueNotifier<double?>(null);
        addTearDown(drag.dispose);
        var selected = 0;
        late StateSetter rebuild;
        await tester.pumpWidget(createTestApp(
          child: StatefulBuilder(builder: (context, setState) {
            rebuild = setState;
            return bar(drag, selected);
          }),
        ));
        await tester.pump();
        expect(indicator(tester).down, isFalse);
        expect(indicator(tester).align, -1.0);

        drag.value = 0.5;
        await tester.pump();
        expect(indicator(tester).down, isTrue);
        expect(indicator(tester).dragging, isTrue);
        expect(indicator(tester).align, closeTo(-0.5, 1e-9));

        drag.value = 1.0;
        await tester.pump();
        expect(indicator(tester).align, closeTo(0.0, 1e-9));

        // The host adopts the tab the swipe settled on, as it lets go.
        drag.value = null;
        rebuild(() => selected = 1);
        await tester.pumpAndSettle();
        expect(indicator(tester).down, isFalse);
        expect(indicator(tester).dragging, isFalse);
        expect(indicator(tester).align, closeTo(0.0, 1e-9));
      });

      testWidgets(
          'let go where the host does not adopt the tab, it settles '
          'back on the selected one', (tester) async {
        final drag = ValueNotifier<double?>(null);
        addTearDown(drag.dispose);
        await tester.pumpWidget(createTestApp(child: bar(drag, 0)));
        await tester.pump();

        drag.value = 1.8;
        await tester.pump();
        drag.value = null;
        await tester.pumpAndSettle();
        expect(indicator(tester).down, isFalse);
        expect(indicator(tester).align, -1.0);
      });
    });
  }
}
