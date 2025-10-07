// lib/widgets/oracle_widgets.dart
// Collection of all Oracle ERP styled widgets

import 'package:flutter/material.dart';
import '../utils/constants.dart';
import 'dart:ui' as ui;

// Export all Oracle components
export 'oracle_theme.dart';
export 'oracle_cards.dart';
export 'oracle_buttons.dart';
export 'oracle_forms.dart';
export 'oracle_layout.dart';
export 'oracle_dialogs.dart';

// ===== Oracle Theme Widget =====
class OracleThemeWidget extends StatelessWidget {
  final Widget child;

  const OracleThemeWidget({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(
        primarySwatch: Colors.blue,
        primaryColor: OracleColors.primaryAccent,
        scaffoldBackgroundColor: OracleColors.background,
        fontFamily: OracleTypography.primaryFont,
        appBarTheme: const AppBarTheme(
          backgroundColor: OracleColors.primaryBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardTheme(
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: OracleBorderRadius.radiusMD),
          color: OracleColors.surface,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: OracleColors.primaryAccent,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: OracleBorderRadius.radiusSM),
            padding: OracleSpacing.paddingMD,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: OracleBorderRadius.radiusSM,
            borderSide: const BorderSide(color: OracleColors.borderLight),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: OracleBorderRadius.radiusSM,
            borderSide: const BorderSide(color: OracleColors.borderLight),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: OracleBorderRadius.radiusSM,
            borderSide: const BorderSide(color: OracleColors.primaryAccent, width: 2),
          ),
          contentPadding: OracleSpacing.paddingMD,
        ),
      ),
      child: child,
    );
  }
}

// ===== Oracle Sidebar Widget =====
class OracleSidebar extends StatefulWidget {
  final List<OracleSidebarItem> items;
  final int selectedIndex;
  final Function(int) onItemSelected;
  final bool isExpanded;
  final VoidCallback? onToggleExpanded;
  final Widget? header;
  final Widget? footer;

  const OracleSidebar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onItemSelected,
    this.isExpanded = true,
    this.onToggleExpanded,
    this.header,
    this.footer,
  });

  @override
  State<OracleSidebar> createState() => _OracleSidebarState();
}

class _OracleSidebarState extends State<OracleSidebar> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _widthAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: OracleAnimations.medium,
      vsync: this,
    );
    _widthAnimation = Tween<double>(
      begin: 70,
      end: 250,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: OracleAnimations.easeInOut,
    ));
    
    if (widget.isExpanded) {
      _animationController.forward();
    }
  }

  @override
  void didUpdateWidget(OracleSidebar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isExpanded != oldWidget.isExpanded) {
      if (widget.isExpanded) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _widthAnimation,
      builder: (context, child) {
        return Container(
          width: _widthAnimation.value,
          decoration: const BoxDecoration(
            color: OracleColors.surface,
            border: Border(
              right: BorderSide(color: OracleColors.borderLight),
            ),
            boxShadow: OracleShadows.cardShadow,
          ),
          child: Column(
            children: [
              if (widget.header != null) widget.header!,
              Expanded(
                child: ListView.builder(
                  padding: OracleSpacing.paddingSM,
                  itemCount: widget.items.length,
                  itemBuilder: (context, index) {
                    final item = widget.items[index];
                    final isSelected = index == widget.selectedIndex;
                    
                    return Container(
                      margin: OracleSpacing.marginSM,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () => widget.onItemSelected(index),
                          borderRadius: OracleBorderRadius.radiusSM,
                          child: Container(
                            padding: OracleSpacing.paddingMD,
                            decoration: BoxDecoration(
                              color: isSelected 
                                  ? OracleColors.primaryAccent.withOpacity(0.1)
                                  : Colors.transparent,
                              borderRadius: OracleBorderRadius.radiusSM,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  item.icon,
                                  color: isSelected 
                                      ? OracleColors.primaryAccent 
                                      : OracleColors.primaryDarkGray,
                                  size: OracleIconSizes.md,
                                ),
                                if (_widthAnimation.value > 100) ...[
                                  SizedBox(width: OracleSpacing.md),
                                  Expanded(
                                    child: Text(
                                      item.title,
                                      style: TextStyle(
                                        color: isSelected 
                                            ? OracleColors.primaryAccent 
                                            : OracleColors.primaryDarkGray,
                                        fontWeight: isSelected 
                                            ? FontWeight.w600 
                                            : FontWeight.normal,
                                        fontSize: OracleTypography.bodyMedium,
                                      ),
                                    ),
                                  ),
                                  if (item.badge != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: OracleColors.primaryRed,
                                        borderRadius: OracleBorderRadius.radiusXS,
                                      ),
                                      child: Text(
                                        item.badge!,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (widget.footer != null) widget.footer!,
            ],
          ),
        );
      },
    );
  }
}

class OracleSidebarItem {
  final IconData icon;
  final String title;
  final String? badge;
  final List<OracleSidebarItem>? children;

  const OracleSidebarItem({
    required this.icon,
    required this.title,
    this.badge,
    this.children,
  });
}

// ===== Oracle Top Navigation Bar =====
class OracleTopNav extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final Widget? leading;
  final VoidCallback? onMenuPressed;
  final Color? backgroundColor;

  const OracleTopNav({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.onMenuPressed,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        color: backgroundColor ?? OracleColors.primaryBlue,
        boxShadow: OracleShadows.cardShadow,
      ),
      child: Row(
        children: [
          if (leading != null) 
            leading!
          else if (onMenuPressed != null)
            IconButton(
              icon: const Icon(Icons.menu, color: Colors.white),
              onPressed: onMenuPressed,
            ),
          SizedBox(width: OracleSpacing.md),
          const Icon(Icons.business, color: Colors.white, size: 30),
          SizedBox(width: OracleSpacing.md),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (actions != null) ...actions!,
        ],
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(60);
}

// ===== Oracle Data Table Widget =====
class OracleDataTable extends StatelessWidget {
  final List<OracleDataColumn> columns;
  final List<OracleDataRow> rows;
  final bool showCheckboxColumn;
  final Function(bool?)? onSelectAll;
  final bool sortAscending;
  final int? sortColumnIndex;
  final Function(int, bool)? onSort;

  const OracleDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.showCheckboxColumn = false,
    this.onSelectAll,
    this.sortAscending = true,
    this.sortColumnIndex,
    this.onSort,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: columns.map((col) => DataColumn(
            label: Text(
              col.label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: OracleColors.primaryDarkGray,
              ),
            ),
            onSort: col.onSort,
          )).toList(),
          rows: rows.map((row) => DataRow(
            cells: row.cells.map((cell) => DataCell(cell.child)).toList(),
            selected: row.selected,
            onSelectChanged: row.onSelectChanged,
          )).toList(),
          showCheckboxColumn: showCheckboxColumn,
          headingRowColor: WidgetStateProperty.all(OracleColors.lightGray),
          dataRowHeight: 60,
          headingRowHeight: 50,
          columnSpacing: 24,
          horizontalMargin: 20,
          sortAscending: sortAscending,
          sortColumnIndex: sortColumnIndex,
        ),
      ),
    );
  }
}

class OracleDataColumn {
  final String label;
  final Function(int, bool)? onSort;

  const OracleDataColumn({
    required this.label,
    this.onSort,
  });
}

class OracleDataRow {
  final List<OracleDataCell> cells;
  final bool selected;
  final Function(bool?)? onSelectChanged;

  const OracleDataRow({
    required this.cells,
    this.selected = false,
    this.onSelectChanged,
  });
}

class OracleDataCell {
  final Widget child;

  const OracleDataCell({required this.child});
}

// ===== Oracle Dashboard Grid =====
class OracleDashboardGrid extends StatelessWidget {
  final List<Widget> children;
  final int crossAxisCount;
  final double mainAxisSpacing;
  final double crossAxisSpacing;
  final double childAspectRatio;

  const OracleDashboardGrid({
    super.key,
    required this.children,
    this.crossAxisCount = 4,
    this.mainAxisSpacing = 16,
    this.crossAxisSpacing = 16,
    this.childAspectRatio = 1.5,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: _getResponsiveCrossAxisCount(context),
      mainAxisSpacing: mainAxisSpacing,
      crossAxisSpacing: crossAxisSpacing,
      childAspectRatio: childAspectRatio,
      children: children,
    );
  }

  int _getResponsiveCrossAxisCount(BuildContext context) {
    if (ScreenSizes.isMobile(context)) return 1;
    if (ScreenSizes.isTablet(context)) return 2;
    return crossAxisCount;
  }
}

// ===== Oracle Responsive Layout =====
class OracleResponsiveLayout extends StatelessWidget {
  final Widget mobile;
  final Widget? tablet;
  final Widget? desktop;

  const OracleResponsiveLayout({
    super.key,
    required this.mobile,
    this.tablet,
    this.desktop,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= ScreenSizes.desktop) {
          return desktop ?? tablet ?? mobile;
        } else if (constraints.maxWidth >= ScreenSizes.tablet) {
          return tablet ?? mobile;
        } else {
          return mobile;
        }
      },
    );
  }
}

// ===== Oracle Page Wrapper =====
class OraclePageWrapper extends StatelessWidget {
  final Widget child;
  final String? title;
  final List<Widget>? actions;
  final bool showBackButton;
  final VoidCallback? onBack;
  final EdgeInsetsGeometry? padding;

  const OraclePageWrapper({
    super.key,
    required this.child,
    this.title,
    this.actions,
    this.showBackButton = false,
    this.onBack,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OracleColors.background,
      body: Column(
        children: [
          if (title != null)
            Container(
              padding: padding ?? OracleSpacing.paddingLG,
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(
                  bottom: BorderSide(color: OracleColors.borderLight),
                ),
              ),
              child: Row(
                children: [
                  if (showBackButton)
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: onBack ?? () => Navigator.of(context).pop(),
                    ),
                  Expanded(
                    child: Text(
                      title!,
                      style: OracleTypography.heading2,
                    ),
                  ),
                  if (actions != null) ...actions!,
                ],
              ),
            ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

// ===== Oracle Loading Widget =====
class OracleLoadingWidget extends StatelessWidget {
  final String? message;
  final double size;
  final Color? color;

  const OracleLoadingWidget({
    super.key,
    this.message,
    this.size = 40,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(
                color ?? OracleColors.primaryAccent,
              ),
              strokeWidth: 3,
            ),
          ),
          if (message != null) ...[
            SizedBox(height: OracleSpacing.md),
            Text(
              message!,
              style: OracleTypography.bodyText.copyWith(
                color: OracleColors.mediumGray,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ===== Oracle Error Widget =====
class OracleErrorWidget extends StatelessWidget {
  final String title;
  final String? message;
  final VoidCallback? onRetry;
  final IconData? icon;

  const OracleErrorWidget({
    super.key,
    this.title = 'حدث خطأ',
    this.message,
    this.onRetry,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: OracleSpacing.paddingXL,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: OracleColors.danger.withOpacity(0.1),
                borderRadius: OracleBorderRadius.radiusCircle,
              ),
              child: Icon(
                icon ?? Icons.error_outline,
                size: 40,
                color: OracleColors.danger,
              ),
            ),
            SizedBox(height: OracleSpacing.lg),
            Text(
              title,
              style: OracleTypography.heading3.copyWith(
                color: OracleColors.danger,
              ),
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              SizedBox(height: OracleSpacing.sm),
              Text(
                message!,
                style: OracleTypography.bodyText.copyWith(
                  color: OracleColors.mediumGray,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (onRetry != null) ...[
              SizedBox(height: OracleSpacing.lg),
              ElevatedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('إعادة المحاولة'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: OracleColors.primaryAccent,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ===== Oracle Floating Action Button =====
class OracleFloatingActionButton extends StatelessWidget {
  final VoidCallback onPressed;
  final Widget child;
  final String? tooltip;
  final Color? backgroundColor;
  final bool mini;

  const OracleFloatingActionButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.tooltip,
    this.backgroundColor,
    this.mini = false,
  });

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      onPressed: onPressed,
      tooltip: tooltip,
      backgroundColor: backgroundColor ?? OracleColors.primaryAccent,
      mini: mini,
      elevation: 4,
      child: child,
    );
  }
}

// ===== Oracle Badge Widget =====
class OracleBadge extends StatelessWidget {
  final Widget child;
  final String? label;
  final int? count;
  final Color? color;
  final bool showZero;

  const OracleBadge({
    super.key,
    required this.child,
    this.label,
    this.count,
    this.color,
    this.showZero = false,
  });

  @override
  Widget build(BuildContext context) {
    final shouldShow = label != null || (count != null && (count! > 0 || showZero));
    
    if (!shouldShow) return child;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          right: -6,
          top: -6,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: color ?? OracleColors.primaryRed,
              borderRadius: OracleBorderRadius.radiusCircle,
            ),
            constraints: const BoxConstraints(
              minWidth: 16,
              minHeight: 16,
            ),
            child: Text(
              label ?? count.toString(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ],
    );
  }
}

// ===== Oracle Chip Widget =====
class OracleChip extends StatelessWidget {
  final String label;
  final VoidCallback? onDeleted;
  final VoidCallback? onPressed;
  final Color? color;
  final Widget? avatar;
  final bool selected;

  const OracleChip({
    super.key,
    required this.label,
    this.onDeleted,
    this.onPressed,
    this.color,
    this.avatar,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(
        label,
        style: TextStyle(
          color: selected ? Colors.white : OracleColors.primaryDarkGray,
          fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      onDeleted: onDeleted,
      avatar: avatar,
      backgroundColor: selected 
          ? (color ?? OracleColors.primaryAccent)
          : (color ?? OracleColors.primaryAccent).withOpacity(0.1),
      shape: RoundedRectangleBorder(
        borderRadius: OracleBorderRadius.radiusLG,
        side: BorderSide(
          color: selected 
              ? (color ?? OracleColors.primaryAccent)
              : (color ?? OracleColors.primaryAccent).withOpacity(0.3),
        ),
      ),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}

// ===== Oracle Divider Widget =====
class OracleDivider extends StatelessWidget {
  final double? height;
  final double? thickness;
  final Color? color;
  final double? indent;
  final double? endIndent;

  const OracleDivider({
    super.key,
    this.height,
    this.thickness,
    this.color,
    this.indent,
    this.endIndent,
  });

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: height ?? 1,
      thickness: thickness ?? 1,
      color: color ?? OracleColors.borderLight,
      indent: indent,
      endIndent: endIndent,
    );
  }
}

// ===== Oracle Expansion Panel =====
class OracleExpansionPanel extends StatefulWidget {
  final String title;
  final Widget content;
  final IconData? icon;
  final bool initiallyExpanded;
  final Function(bool)? onExpansionChanged;

  const OracleExpansionPanel({
    super.key,
    required this.title,
    required this.content,
    this.icon,
    this.initiallyExpanded = false,
    this.onExpansionChanged,
  });

  @override
  State<OracleExpansionPanel> createState() => _OracleExpansionPanelState();
}

class _OracleExpansionPanelState extends State<OracleExpansionPanel> {
  late bool _isExpanded;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ExpansionTile(
        title: Row(
          children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, color: OracleColors.primaryAccent),
              SizedBox(width: OracleSpacing.sm),
            ],
            Text(
              widget.title,
              style: OracleTypography.heading6.copyWith(
                color: OracleColors.primaryDarkGray,
              ),
            ),
          ],
        ),
        initiallyExpanded: _isExpanded,
        onExpansionChanged: (expanded) {
          setState(() {
            _isExpanded = expanded;
          });
          widget.onExpansionChanged?.call(expanded);
        },
        children: [
          Padding(
            padding: OracleSpacing.paddingLG,
            child: widget.content,
          ),
        ],
      ),
    );
  }
}


