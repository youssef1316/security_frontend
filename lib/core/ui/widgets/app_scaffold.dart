import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../breakpoints.dart';
import 'registry_rule.dart';

/// One menu entry. [location] is the route path the entry opens.
@immutable
class AppNavItem {
  const AppNavItem({
    required this.label,
    required this.icon,
    required this.location,
  });

  final String label;
  final IconData icon;
  final String location;
}

/// Whether [itemLocation] contains [currentLocation], matching whole path
/// segments: `/student/courses` is inside `/student`, `/students-admin/x` is
/// not. The root `/` only matches itself. Query and fragment are ignored.
bool navLocationMatches(String itemLocation, String? currentLocation) {
  if (currentLocation == null) return false;
  final current = _cleanPath(currentLocation);
  final item = _cleanPath(itemLocation);
  if (item == '/') return current == '/';
  return current == item || current.startsWith('$item/');
}

String _cleanPath(String location) {
  var path = Uri.tryParse(location)?.path ?? location;
  if (path.length > 1 && path.endsWith('/')) {
    path = path.substring(0, path.length - 1);
  }
  return path.isEmpty ? '/' : path;
}

/// The index of the selected item: the matching one with the longest
/// location (so `/offerings/1/assignments` beats `/offerings`), or null.
int? selectedNavIndex(List<AppNavItem> items, String? currentLocation) {
  int? best;
  var bestLength = -1;
  for (var i = 0; i < items.length; i++) {
    final location = items[i].location;
    if (navLocationMatches(location, currentLocation) &&
        location.length > bestLength) {
      best = i;
      bestLength = location.length;
    }
  }
  return best;
}

/// The page frame: app bar, navigation and centred, scrolling content.
///
/// - below 840 wide the navigation is a [Drawer] behind the app bar menu
///   button, from 840 a [NavigationRail], from 1200 an extended rail;
/// - with no [destinations] (for example the login page) there is neither;
/// - with [onToggleRail], a menu button in the app bar hides or shows the
///   rail ([railVisible]); the drawer sizes are unchanged;
/// - the browser tab title is "[title] · SecureLearn";
/// - the app bar ends in the registry rule (a double hairline);
/// - [railFooter] sits at the foot of the extended rail only (not on the
///   compact rail, not in the drawer); [boardGround] paints the page ground
///   in the board colour (the sign-in page).
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.title,
    required this.body,
    this.destinations = const [],
    this.currentLocation,
    this.onNavigate,
    this.railVisible = true,
    this.onToggleRail,
    this.actions = const [],
    this.floatingActionButton,
    this.drawerHeader,
    this.railFooter,
    this.boardGround = false,
  });

  final String title;
  final Widget body;
  final List<AppNavItem> destinations;
  final String? currentLocation;
  final ValueChanged<AppNavItem>? onNavigate;
  final bool railVisible;
  final VoidCallback? onToggleRail;
  final List<Widget> actions;
  final Widget? floatingActionButton;
  final Widget? drawerHeader;
  final Widget? railFooter;
  final bool boardGround;

  @override
  Widget build(BuildContext context) {
    final size = WindowSize.of(context);
    final hasNav = destinations.isNotEmpty;
    final useRail =
        hasNav && (size == WindowSize.expanded || size == WindowSize.large);
    final useDrawer = hasNav && !useRail;
    final canToggle = useRail && onToggleRail != null;
    final showRail = useRail && (railVisible || onToggleRail == null);
    final selected = selectedNavIndex(destinations, currentLocation);
    final horizontal = size == WindowSize.compact ? 16.0 : 24.0;

    final content = FocusTraversalGroup(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: horizontal,
          vertical: size == WindowSize.compact ? 16 : 24,
        ),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: contentMaxWidth),
            child: SizedBox(width: double.infinity, child: body),
          ),
        ),
      ),
    );

    return Title(
      title: '$title · SecureLearn',
      color: Theme.of(context).colorScheme.primary,
      child: Scaffold(
        backgroundColor: boardGround
            ? Theme.of(context).colorScheme.surfaceContainer
            : null,
        appBar: AppBar(
          bottom: const RegistryRule(),
          leading: canToggle
              ? IconButton(
                  icon: Icon(railVisible ? Icons.menu_open : Icons.menu),
                  tooltip: railVisible ? 'Hide menu' : 'Show menu',
                  onPressed: onToggleRail,
                )
              : null,
          title: Text(title),
          actions: actions,
        ),
        drawer: useDrawer
            ? _NavDrawer(
                header: drawerHeader,
                items: destinations,
                selected: selected,
                onNavigate: onNavigate,
              )
            : null,
        floatingActionButton: floatingActionButton,
        body: showRail
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _NavRail(
                    items: destinations,
                    selected: selected,
                    extended: size == WindowSize.large,
                    footer: railFooter,
                    onNavigate: onNavigate,
                  ),
                  const VerticalDivider(width: 1, thickness: 1),
                  Expanded(child: content),
                ],
              )
            : content,
      ),
    );
  }
}

class _NavDrawer extends StatelessWidget {
  const _NavDrawer({
    required this.header,
    required this.items,
    required this.selected,
    required this.onNavigate,
  });

  final Widget? header;
  final List<AppNavItem> items;
  final int? selected;
  final ValueChanged<AppNavItem>? onNavigate;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: ListView(
          children: [
            if (header != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: header,
              ),
            for (var i = 0; i < items.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: _FocusRing(
                  child: ListTile(
                    selected: i == selected,
                    leading: Icon(items[i].icon),
                    title: Text(
                      items[i].label,
                      style: i == selected
                          ? const TextStyle(fontWeight: FontWeight.w600)
                          : null,
                    ),
                    onTap: () {
                      Navigator.of(context).pop();
                      onNavigate?.call(items[i]);
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A 2 px petrol ring drawn inside a drawer tile while it has keyboard focus.
/// A [ListTile] cannot draw a ring by itself.
class _FocusRing extends StatefulWidget {
  const _FocusRing({required this.child});

  final Widget child;

  @override
  State<_FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<_FocusRing> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final ring =
        _focused &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (value) => setState(() => _focused = value),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(controlRadius),
          border: Border.all(
            color: ring
                ? Theme.of(context).colorScheme.primary
                : Colors.transparent,
            width: 2,
          ),
        ),
        child: widget.child,
      ),
    );
  }
}

class _NavRail extends StatelessWidget {
  const _NavRail({
    required this.items,
    required this.selected,
    required this.extended,
    required this.footer,
    required this.onNavigate,
  });

  final List<AppNavItem> items;
  final int? selected;
  final bool extended;
  final Widget? footer;
  final ValueChanged<AppNavItem>? onNavigate;

  @override
  Widget build(BuildContext context) {
    // A rail does not scroll by itself: scroll it when the window is short.
    final rail = LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: NavigationRail(
              extended: extended,
              selectedIndex: selected,
              labelType: extended
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              onDestinationSelected: (i) => onNavigate?.call(items[i]),
              destinations: [
                for (final item in items)
                  NavigationRailDestination(
                    icon: Icon(item.icon),
                    label: Text(item.label),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (footer == null || !extended) return rail;
    return Column(
      children: [
        Expanded(child: rail),
        footer!,
      ],
    );
  }
}
