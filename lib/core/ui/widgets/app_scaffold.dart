import 'package:flutter/material.dart';

import '../breakpoints.dart';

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
/// - the browser tab title is "[title] · SecureLearn".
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
        padding: EdgeInsets.symmetric(horizontal: horizontal, vertical: 16),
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
        appBar: AppBar(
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
              ListTile(
                selected: i == selected,
                leading: Icon(items[i].icon),
                title: Text(items[i].label),
                onTap: () {
                  Navigator.of(context).pop();
                  onNavigate?.call(items[i]);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _NavRail extends StatelessWidget {
  const _NavRail({
    required this.items,
    required this.selected,
    required this.extended,
    required this.onNavigate,
  });

  final List<AppNavItem> items;
  final int? selected;
  final bool extended;
  final ValueChanged<AppNavItem>? onNavigate;

  @override
  Widget build(BuildContext context) {
    // A rail does not scroll by itself: scroll it when the window is short.
    return LayoutBuilder(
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
  }
}
