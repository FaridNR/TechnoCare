import 'package:flutter/material.dart';
import '../models/facility_models.dart';
import '../theme/app_theme.dart';

/// Filter bar bulat yang memanjang horizontal dengan pencarian inline serta filter status dan gedung.
class ExpandableReportFilterBar extends StatefulWidget {
  final List<ReportStatus> availableStatuses;
  final List<String> buildings;
  final ReportStatus? selectedStatus;
  final String? selectedBuilding;
  final String searchQuery;
  final TextEditingController searchController;
  final String searchHint;
  final ValueChanged<ReportStatus?> onStatusChanged;
  final ValueChanged<String?> onBuildingChanged;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onResetFilters;
  final Key circleButtonKey;
  final Key expandedMenuKey;

  const ExpandableReportFilterBar({
    super.key,
    required this.availableStatuses,
    required this.buildings,
    required this.selectedStatus,
    required this.selectedBuilding,
    required this.searchQuery,
    required this.searchController,
    required this.searchHint,
    required this.onStatusChanged,
    required this.onBuildingChanged,
    required this.onSearchChanged,
    required this.onResetFilters,
    this.circleButtonKey = const Key('filter_circle_button'),
    this.expandedMenuKey = const Key('filter_expanded_menu'),
  });

  @override
  State<ExpandableReportFilterBar> createState() => _ExpandableReportFilterBarState();
}

class _ExpandableReportFilterBarState extends State<ExpandableReportFilterBar>
    with SingleTickerProviderStateMixin {
  bool _isFilterMenuOpen = false;
  bool _isSearchingFilter = false;
  late final AnimationController _filterAnimController;
  late final Animation<double> _filterExpandAnim;

  @override
  void initState() {
    super.initState();
    _filterAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _filterExpandAnim = CurvedAnimation(
      parent: _filterAnimController,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void dispose() {
    _filterAnimController.dispose();
    super.dispose();
  }

  bool get _hasActiveFilter =>
      widget.selectedStatus != null ||
      widget.selectedBuilding != null ||
      widget.searchQuery.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final hasActiveFilter = _hasActiveFilter;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _buildCircleButton(hasActiveFilter),
          Expanded(
            child: AnimatedBuilder(
              animation: _filterExpandAnim,
              builder: (context, child) {
                if (_filterAnimController.value == 0.0 && !_isFilterMenuOpen) {
                  return const SizedBox.shrink();
                }
                return child!;
              },
              child: SizeTransition(
                axis: Axis.horizontal,
                alignment: Alignment.centerLeft,
                sizeFactor: _filterExpandAnim,
                child: FadeTransition(
                  opacity: _filterExpandAnim,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: _buildExpandedMenu(hasActiveFilter),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCircleButton(bool hasActiveFilter) {
    return Tooltip(
      message: _isFilterMenuOpen
          ? 'Tutup Filter & Pencarian'
          : 'Filter & Pencarian Laporan',
      child: InkWell(
        key: widget.circleButtonKey,
        onTap: () {
          setState(() {
            _isFilterMenuOpen = !_isFilterMenuOpen;
            if (_isFilterMenuOpen) {
              _filterAnimController.forward();
            } else {
              _isSearchingFilter = false;
              _filterAnimController.reverse();
            }
          });
        },
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _isFilterMenuOpen
                    ? AppTheme.primary
                    : (hasActiveFilter ? AppTheme.primaryContainer : Colors.white),
                shape: BoxShape.circle,
                border: Border.all(
                  color: _isFilterMenuOpen
                      ? AppTheme.primary
                      : (hasActiveFilter ? AppTheme.primary : AppTheme.border),
                  width: hasActiveFilter || _isFilterMenuOpen ? 1.5 : 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: RotationTransition(
                turns: Tween<double>(begin: 0.0, end: 0.5).animate(_filterExpandAnim),
                child: Icon(
                  _isFilterMenuOpen ? Icons.close_rounded : Icons.tune_rounded,
                  size: 20,
                  color: _isFilterMenuOpen
                      ? Colors.white
                      : (hasActiveFilter ? AppTheme.primary : AppTheme.textPrimary),
                ),
              ),
            ),
            if (hasActiveFilter && !_isFilterMenuOpen)
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildExpandedMenu(bool hasActiveFilter) {
    return Container(
      key: widget.expandedMenuKey,
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: _isSearchingFilter
            ? _buildInlineSearchField()
            : _buildFilterActionButtons(hasActiveFilter),
      ),
    );
  }

  Widget _buildInlineSearchField() {
    return Row(
      children: [
        const SizedBox(width: 8),
        IconButton(
          icon: const Icon(Icons.arrow_back_rounded, size: 18, color: AppTheme.textSecondary),
          tooltip: 'Kembali ke Filter',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          onPressed: () => setState(() => _isSearchingFilter = false),
        ),
        Expanded(
          child: TextField(
            controller: widget.searchController,
            autofocus: true,
            style: const TextStyle(fontSize: 13, color: AppTheme.textPrimary),
            decoration: InputDecoration(
              hintText: widget.searchHint,
              hintStyle: TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary.withValues(alpha: 0.7),
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
              isDense: true,
            ),
            onChanged: (val) => widget.onSearchChanged(val.trim()),
          ),
        ),
        if (widget.searchQuery.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.clear_rounded, size: 16, color: AppTheme.textSecondary),
            tooltip: 'Hapus Pencarian',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: () {
              widget.searchController.clear();
              widget.onSearchChanged('');
            },
          ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildFilterActionButtons(bool hasActiveFilter) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      child: Row(
        children: [
          InkWell(
            onTap: () => setState(() => _isSearchingFilter = true),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: widget.searchQuery.isNotEmpty
                    ? AppTheme.primaryContainer
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: widget.searchQuery.isNotEmpty ? AppTheme.primary : Colors.transparent,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.search_rounded,
                    size: 14,
                    color: widget.searchQuery.isNotEmpty ? AppTheme.primary : AppTheme.textSecondary,
                  ),
                  const SizedBox(width: 3),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 70),
                    child: Text(
                      widget.searchQuery.isNotEmpty ? widget.searchQuery : 'Cari',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: widget.searchQuery.isNotEmpty ? FontWeight.bold : FontWeight.w600,
                        color: widget.searchQuery.isNotEmpty ? AppTheme.primary : AppTheme.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
          _buildCompactStatusPill(),
          const SizedBox(width: 4),
          _buildCompactBuildingPill(),
          if (hasActiveFilter) ...[
            const SizedBox(width: 4),
            Tooltip(
              message: 'Reset Semua Filter',
              child: InkWell(
                onTap: () {
                  setState(() => _isSearchingFilter = false);
                  widget.onResetFilters();
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFFCA5A5)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.refresh_rounded, size: 13, color: Color(0xFFDC2626)),
                      SizedBox(width: 2),
                      Text(
                        'Reset',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCompactStatusPill() {
    final hasFilter = widget.selectedStatus != null;
    final activeColor = hasFilter ? widget.selectedStatus!.color : AppTheme.textSecondary;
    final activeBg = hasFilter ? widget.selectedStatus!.containerColor : const Color(0xFFF1F5F9);
    final activeBorder = hasFilter ? widget.selectedStatus!.color : Colors.transparent;

    return _buildPillPopup(
      tooltip: 'Pilih Status',
      label: widget.selectedStatus?.label ?? 'Status',
      icon: hasFilter ? widget.selectedStatus!.icon : Icons.filter_list_rounded,
      activeColor: activeColor,
      activeBg: activeBg,
      activeBorder: activeBorder,
      isFiltered: hasFilter,
      onSelectedIndex: (idx) {
        if (idx == 0) {
          widget.onStatusChanged(null);
        } else {
          widget.onStatusChanged(widget.availableStatuses[idx - 1]);
        }
      },
      items: [
        _buildMenuOption(
          value: 0,
          label: 'Semua Status',
          isSelected: widget.selectedStatus == null,
          activeColor: AppTheme.primary,
        ),
        const PopupMenuDivider(height: 1),
        ...List.generate(widget.availableStatuses.length, (i) {
          final st = widget.availableStatuses[i];
          return _buildMenuOption(
            value: i + 1,
            label: st.label,
            isSelected: widget.selectedStatus == st,
            activeColor: st.color,
            dotColor: st.color,
          );
        }),
      ],
    );
  }

  Widget _buildCompactBuildingPill() {
    final hasFilter = widget.selectedBuilding != null;
    final activeColor = hasFilter ? AppTheme.primary : AppTheme.textSecondary;
    final activeBg = hasFilter ? AppTheme.primaryContainer : const Color(0xFFF1F5F9);
    final activeBorder = hasFilter ? AppTheme.primary : Colors.transparent;

    return _buildPillPopup(
      tooltip: 'Pilih Gedung',
      label: widget.selectedBuilding ?? 'Gedung',
      icon: Icons.apartment_rounded,
      activeColor: activeColor,
      activeBg: activeBg,
      activeBorder: activeBorder,
      isFiltered: hasFilter,
      onSelectedIndex: (idx) {
        if (idx == 0) {
          widget.onBuildingChanged(null);
        } else {
          widget.onBuildingChanged(widget.buildings[idx - 1]);
        }
      },
      items: [
        _buildMenuOption(
          value: 0,
          label: 'Semua Gedung',
          isSelected: widget.selectedBuilding == null,
          activeColor: AppTheme.primary,
        ),
        const PopupMenuDivider(height: 1),
        ...List.generate(widget.buildings.length, (i) {
          final bldg = widget.buildings[i];
          return _buildMenuOption(
            value: i + 1,
            label: bldg,
            isSelected: widget.selectedBuilding == bldg,
            activeColor: AppTheme.primary,
            leadingIcon: Icons.business_outlined,
          );
        }),
      ],
    );
  }

  Widget _buildPillPopup({
    required String tooltip,
    required String label,
    required IconData icon,
    required Color activeColor,
    required Color activeBg,
    required Color activeBorder,
    required bool isFiltered,
    required ValueChanged<int> onSelectedIndex,
    required List<PopupMenuEntry<int>> items,
  }) {
    return Theme(
      data: Theme.of(context).copyWith(
        popupMenuTheme: const PopupMenuThemeData(
          surfaceTintColor: Colors.transparent,
        ),
      ),
      child: PopupMenuButton<int>(
        tooltip: tooltip,
        position: PopupMenuPosition.under,
        offset: const Offset(0, 6),
        elevation: 6,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppTheme.border, width: 1.2),
        ),
        onSelected: onSelectedIndex,
        itemBuilder: (_) => items,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: activeBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: activeBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: activeColor),
              const SizedBox(width: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 80),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isFiltered ? FontWeight.bold : FontWeight.w600,
                    color: isFiltered ? activeColor : AppTheme.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 2),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: activeColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  PopupMenuItem<int> _buildMenuOption({
    required int value,
    required String label,
    required bool isSelected,
    required Color activeColor,
    Color? dotColor,
    IconData? leadingIcon,
  }) {
    return PopupMenuItem<int>(
      value: value,
      child: Row(
        children: [
          Icon(
            isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            size: 18,
            color: isSelected ? activeColor : AppTheme.textSecondary.withValues(alpha: 0.5),
          ),
          if (dotColor != null) ...[
            const SizedBox(width: 8),
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
            ),
          ],
          if (leadingIcon != null) ...[
            const SizedBox(width: 8),
            Icon(leadingIcon, size: 16, color: AppTheme.textSecondary),
          ],
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? activeColor : AppTheme.textPrimary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
