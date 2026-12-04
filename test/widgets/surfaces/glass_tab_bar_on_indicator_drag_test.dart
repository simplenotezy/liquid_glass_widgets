// GlassTabBar.onIndicatorDrag: a finger dragging along the bar tells the host
// where it has the indicator, as a tab position, then null once let go, after
// onTabSelected names the tab it settles on.
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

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
      (ValueChanged<double?> told, ValueChanged<int> selected) =>
          GlassTabBar.bottom(
            tabs: _tabs,
            selectedIndex: 0,
            onTabSelected: selected,
            maskingQuality: MaskingQuality.off,
            onIndicatorDrag: told,
          ),
    ),
    (
      'searchable',
      (ValueChanged<double?> told, ValueChanged<int> selected) =>
          GlassTabBar.searchable(
            tabs: _tabs,
            selectedIndex: 0,
            onTabSelected: selected,
            maskingQuality: MaskingQuality.off,
            searchConfig: GlassSearchBarConfig(onSearchToggle: (_) {}),
            onIndicatorDrag: told,
          ),
    ),
  ]) {
    testWidgets(
        'GlassTabBar.$name onIndicatorDrag follows a finger along the bar, '
        'then says null after the tab it settles on', (tester) async {
      final events = <Object?>[];
      await tester.pumpWidget(createTestApp(
        child: bar((p) => events.add(p), (i) => events.add('tab $i')),
      ));
      await tester.pump();

      final first = tester.getCenter(find.text('Home').first);
      final last = tester.getCenter(find.text('Saved').first);
      final gesture = await tester.startGesture(first);
      for (var i = 1; i <= 10; i++) {
        await gesture.moveTo(Offset.lerp(first, last, i / 10)!);
        await tester.pump();
      }
      final positions = events.whereType<double>().toList();
      expect(positions, isNotEmpty);
      expect(positions.every((p) => p >= 0 && p <= 2), isTrue);
      expect(positions.last, greaterThan(1.5));
      // Forward along the bar, forward through the tabs.
      expect(positions.first, lessThan(positions.last));

      await gesture.up();
      await tester.pumpAndSettle();
      expect(events.last, isNull);
      expect(events[events.length - 2], 'tab 2');
    });

    testWidgets('GlassTabBar.$name onIndicatorDrag says nothing for a tap',
        (tester) async {
      final events = <Object?>[];
      await tester.pumpWidget(createTestApp(
        child: bar((p) => events.add(p), (i) => events.add('tab $i')),
      ));
      await tester.pump();
      await tester.tap(find.text('Saved').first);
      await tester.pumpAndSettle();
      expect(events, ['tab 2']);
    });
  }
}
