import 'package:flutter/material.dart';

import 'pages/admin_page.dart';
import 'pages/apply_page.dart';
import 'pages/gate_staff_page.dart';
import 'pages/student_page.dart';
import 'styles/app_theme.dart';

class MECLeaveApp extends StatefulWidget {
  const MECLeaveApp({super.key});

  @override
  State<MECLeaveApp> createState() => _MECLeaveAppState();
}

class _MECLeaveAppState extends State<MECLeaveApp> {
  static const _tabs = <_ShellTab>[
    _ShellTab(label: 'Students', route: 'students'),
    _ShellTab(label: 'Apply', route: 'apply'),
    _ShellTab(label: 'Gate', route: 'gate'),
    _ShellTab(label: 'Admin', route: 'admin'),
  ];

  int _currentIndex = 0;

  final _pages = const [
    StudentPage(),
    ApplyPage(),
    GateStaffPage(),
    AdminPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MEC Leave Desk',
      theme: AppTheme.buildTheme(),
      home: Container(
        decoration: AppTheme.gradientBackground,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Column(
              children: [
                _ShellHeader(
                  tabs: _tabs,
                  activeIndex: _currentIndex,
                  onSelect: (value) => setState(() => _currentIndex = value),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: IndexedStack(
                      key: ValueKey<int>(_currentIndex),
                      index: _currentIndex,
                      children: _pages,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShellTab {
  const _ShellTab({required this.label, required this.route});

  final String label;
  final String route;
}

class _ShellHeader extends StatelessWidget {
  const _ShellHeader({
    required this.tabs,
    required this.activeIndex,
    required this.onSelect,
  });

  final List<_ShellTab> tabs;
  final int activeIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final isCompact = width < 520;
        final title = Text(
          'MEC Leave Desk',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppTheme.accentPrimary,
              ),
        );
        const tagline = Text(
          'Digitized approvals for MEC',
          style: TextStyle(color: AppTheme.textMuted),
        );

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xE6050A14),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppTheme.borderSoft),
            boxShadow: const [
              BoxShadow(
                color: Color(0x66000000),
                blurRadius: 40,
                offset: Offset(0, 25),
              ),
            ],
          ),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isCompact) ...[
                title,
                const SizedBox(height: 6),
                tagline,
              ] else
                SizedBox(
                  width: width,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      title,
                      tagline,
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: List.generate(tabs.length, (index) {
                  final tab = tabs[index];
                  final selected = index == activeIndex;
                  return GestureDetector(
                    onTap: () => onSelect(index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: selected
                            ? const Color(0x403963F1)
                            : Colors.transparent,
                        border: Border.all(
                          color: selected
                              ? Colors.transparent
                              : AppTheme.borderSoft,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            tab.label,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: selected ? Colors.white : AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }
}
