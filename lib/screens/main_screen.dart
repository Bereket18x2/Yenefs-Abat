import 'dart:async';

import 'package:flutter/material.dart';

import 'package:yenefs_abat/app_exports.dart';

/// Tab indices, shared with HomeScreen's quick actions via onNavigate.
class MainTabs {
  MainTabs._();
  static const int home = 0;
  static const int confess = 1;
  static const int calendar = 2;
  static const int penance = 3;
  static const int church = 4;
  static const int more = 5;
}

class MainScreen extends StatefulWidget {
  final bool isDark;
  final VoidCallback onToggleTheme;
  final UserProfile profile;
  /// Called after the user signs out from Settings.
  final VoidCallback? onSignedOut;
  const MainScreen({super.key, required this.isDark, required this.onToggleTheme, required this.profile, this.onSignedOut});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _idx = MainTabs.home;
  Timer? _angelReturn;

  @override
  void dispose() {
    _angelReturn?.cancel();
    angelSuppressedNotifier.value = false;
    super.dispose();
  }

  // Hide the floating angel while the user scrolls vertically; bring it
  // back shortly after scrolling stops.
  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    if (n is ScrollStartNotification || (n is ScrollUpdateNotification && n.dragDetails != null)) {
      _angelReturn?.cancel();
      angelSuppressedNotifier.value = true;
    } else if (n is ScrollEndNotification) {
      _angelReturn?.cancel();
      _angelReturn = Timer(const Duration(milliseconds: 900), () => angelSuppressedNotifier.value = false);
    }
    return false;
  }

  // Release builds' icon tree-shaker (ConstFinder) can't resolve icons read
  // out of a runtime list/map, which once broke `flutter build apk
  // --release`. A switch returning literal Icons.* constants is traceable.
  IconData _navIcon(int i, bool active) {
    switch ((i, active)) {
      case (0, true): return Icons.home_rounded;
      case (0, false): return Icons.home_outlined;
      case (1, true): return Icons.church;
      case (1, false): return Icons.church_outlined;
      case (2, true): return Icons.calendar_month;
      case (2, false): return Icons.calendar_month_outlined;
      case (3, true): return Icons.auto_stories;
      case (3, false): return Icons.auto_stories_outlined;
      case (4, true): return Icons.location_on;
      case (4, false): return Icons.location_on_outlined;
      case (_, true): return Icons.settings;
      default: return Icons.settings_outlined;
    }
  }

  static const _labels = ['Home', 'Confess', 'Calendar', 'Penance', 'Church', 'More'];
  static const _labelsAm = ['ዋና', 'ንስሐ', 'ቀን መቁጠሪያ', 'ቀኖና', 'ቤተ ክርስቲያን', 'ተጨማሪ'];

  Widget _screen(int i) {
    switch (i) {
      case MainTabs.home:
        return HomeScreen(isDark: widget.isDark, onToggleTheme: widget.onToggleTheme, profile: widget.profile, onNavigate: (t) => setState(() => _idx = t));
      case MainTabs.confess: return ConfessScreen(isDark: widget.isDark);
      case MainTabs.calendar: return CalendarScreen(isDark: widget.isDark);
      case MainTabs.penance: return PenanceScreen(isDark: widget.isDark);
      case MainTabs.church: return PriestScreen(isDark: widget.isDark);
      default: return MoreScreen(isDark: widget.isDark, onSignedOut: widget.onSignedOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors(widget.isDark);
    return PopScope(
      // Back from any tab returns Home first, rather than leaving the app.
      canPop: _idx == MainTabs.home,
      onPopInvokedWithResult: (didPop, _) { if (!didPop) setState(() => _idx = MainTabs.home); },
      child: Scaffold(
        body: Stack(children: [
          NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: KeyedSubtree(key: ValueKey(_idx), child: _screen(_idx)),
          )),
          ValueListenableBuilder<bool>(
            valueListenable: angelVisibleNotifier,
            builder: (context, visible, _) => visible ? FloatingAngelOverlay(isDark: widget.isDark) : const SizedBox.shrink(),
          ),
        ]),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            color: c.hero,
            boxShadow: [BoxShadow(color: Colors.black.withAlpha(widget.isDark ? 70 : 24), blurRadius: 12, offset: const Offset(0, -2))],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            ManuscriptBand(isDark: widget.isDark, height: 10),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
                child: Row(children: List.generate(_labels.length, (i) => Expanded(child: _navItem(c, i)))),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _navItem(AppColors c, int i) {
    final active = _idx == i;
    final color = active ? c.burgundy : c.muted;
    return Semantics(
      button: true,
      selected: active,
      label: '${_labels[i]}, ${_labelsAm[i]}',
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => setState(() => _idx = i),
        child: ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                width: active ? 52 : 36, height: 30,
                decoration: BoxDecoration(
                  color: active ? c.goldBg : Colors.transparent,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: active ? c.gold.withAlpha(150) : Colors.transparent, width: 0.8),
                ),
                child: Icon(_navIcon(i, active), color: color, size: 21),
              ),
              const SizedBox(height: 3),
              // Capped scaling: the bar must stay one line even at the
              // largest in-app text size; full-size labels are in Semantics.
              Text(_labels[i],
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                  textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.1),
                  style: TextStyle(fontSize: 10.5, color: color, fontWeight: active ? FontWeight.w800 : FontWeight.w500)),
            ]),
          ),
        ),
      ),
    );
  }
}
