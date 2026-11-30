import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../logic/calculator.dart';
import '../state/app_state.dart';
import 'pages/compare_page.dart';
import 'pages/models_page.dart';
import 'pages/planner_page.dart';
import 'pages/settings_page.dart';
import 'widgets/brand.dart';
import 'widgets/common.dart';

class HomeShell extends StatefulWidget {
  final AppState state;

  const HomeShell({super.key, required this.state});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

const int kInitialTab = 0;

class _HomeShellState extends State<HomeShell> {
  int _index = kInitialTab;

  static const _destinations = [
    _Destination('规划器', Icons.donut_large_rounded, Icons.donut_large_outlined),
    _Destination('对比', Icons.bar_chart_rounded, Icons.bar_chart_outlined),
    _Destination('模型库', Icons.dns_rounded, Icons.dns_outlined),
    _Destination('设置', Icons.tune_rounded, Icons.tune_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 880;
    final pages = [
      PlannerPage(state: widget.state),
      ComparePage(state: widget.state),
      ModelsPage(state: widget.state),
      SettingsPage(state: widget.state),
    ];
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: OceanBackground(
        child: SafeArea(
          child: Row(
            children: [
              if (wide)
                _Sidebar(
                  index: _index,
                  onSelect: (i) => setState(() => _index = i),
                  state: widget.state,
                ),
              Expanded(
                child: IndexedStack(
                  index: _index,
                  children: pages,
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              height: 66,
              backgroundColor: scheme.surface.withValues(alpha: 0.98),
              indicatorColor: scheme.primary.withValues(alpha: 0.14),
              labelBehavior:
                  NavigationDestinationLabelBehavior.onlyShowSelected,
              destinations: [
                for (final destination in _destinations)
                  NavigationDestination(
                    icon: Icon(destination.icon),
                    selectedIcon:
                        Icon(destination.selectedIcon, color: scheme.primary),
                    label: destination.label,
                  ),
              ],
            ),
    );
  }
}

class _Destination {
  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const _Destination(this.label, this.icon, this.selectedIcon);
}

class _Sidebar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onSelect;
  final AppState state;

  const _Sidebar({
    required this.index,
    required this.onSelect,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final plan = state.plan;

    return Container(
      width: 238,
      margin: const EdgeInsets.fromLTRB(16, 16, 0, 16),
      padding: const EdgeInsets.fromLTRB(14, 20, 14, 16),
      decoration: BoxDecoration(
        color: isDark
            ? scheme.surface.withValues(alpha: 0.55)
            : Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : scheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                const FishRiceMark(size: 44),
                const SizedBox(width: 11),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'fish_rice',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.4,
                        color: scheme.onSurface,
                      ),
                    ),
                    Text(
                      '大肥鱼 × 米饭',
                      style: TextStyle(
                        fontSize: 10,
                        letterSpacing: 0.3,
                        color: scheme.onSurface.withValues(alpha: 0.45),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          for (var i = 0; i < _HomeShellState._destinations.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: _NavItem(
                destination: _HomeShellState._destinations[i],
                selected: index == i,
                onTap: () => onSelect(i),
              ),
            ),
          const Spacer(),
          _SidebarSummary(state: state, plan: plan),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              'tier 1 · macOS / Windows / Android',
              style: TextStyle(
                fontSize: 9,
                height: 1.4,
                color: scheme.onSurface.withValues(alpha: 0.3),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final _Destination destination;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: selected
                ? scheme.primary.withValues(alpha: isDark ? 0.16 : 0.09)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? scheme.primary.withValues(alpha: 0.22)
                  : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected ? destination.selectedIcon : destination.icon,
                size: 19,
                color: selected
                    ? scheme.primary
                    : scheme.onSurface.withValues(alpha: 0.55),
              ),
              const SizedBox(width: 11),
              Text(
                destination.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected
                      ? scheme.primary
                      : scheme.onSurface.withValues(alpha: 0.62),
                ),
              ),
              const Spacer(),
              if (selected)
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: scheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarSummary extends StatelessWidget {
  final AppState state;
  final PlanResult plan;

  const _SidebarSummary({required this.state, required this.plan});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary.withValues(alpha: 0.16),
            scheme.primary.withValues(alpha: 0.04),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.primary.withValues(alpha: 0.18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.waves_rounded, size: 13, color: scheme.primary),
              const SizedBox(width: 5),
              Text(
                '当前方案',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            formatMoney(state.config.budget, state.config.currency),
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '≈ ${formatTokens(plan.totalTokens)} tokens',
            style: TextStyle(
              fontSize: 11,
              color: scheme.onSurface.withValues(alpha: 0.55),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: (plan.budget > 0 ? plan.totalSpend / plan.budget : 0.0)
                  .clamp(0.0, 1.0),
              minHeight: 4,
              backgroundColor:
                  scheme.surfaceContainerHighest.withValues(alpha: 0.7),
              valueColor: AlwaysStoppedAnimation(scheme.primary),
            ),
          ),
        ],
      ),
    );
  }
}
