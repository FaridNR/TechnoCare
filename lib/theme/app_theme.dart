import 'package:flutter/material.dart';

class AppTheme {
  // Core Semantic Palette
  static const Color primary = Color(0xFF15803D); // Vibrant Emerald Green
  static const Color primaryDark = Color(0xFF0F4A25); // Deep Forest Green (Anchor & Action)
  static const Color primaryContainer = Color(0xFFDCFCE7); // Mint Glow Container
  static const Color secondary = Color(0xFF059669); // Crisp Sage Green
  static const Color accent = Color(0xFFB45309); // High-Contrast Amber Alert (WCAG AA)
  static const Color background = Color(0xFFF6F9F7); // Biophilic Off-White Canvas
  static const Color surface = Color(0xFFFFFFFF); // Clean White Card Surface
  static const Color surfaceMuted = Color(0xFFEEF5F1); // Soft Sage/Pistachio Tinted Surface
  static const Color border = Color(0xFFE0ECE5); // Delicate Bio-Border
  static const Color textPrimary = Color(0xFF0F1E17); // Deep Charcoal Slate
  static const Color textSecondary = Color(0xFF4B6056); // Muted Forest Gray
  static const Color urgentRed = Color(0xFFDC2626); // High Priority Urgent Red
  static const Color urgentContainer = Color(0xFFFEE2E2); // Alert Pink/Red Tint
  static const Color mintAccent = Color(0xFFA7F3D0); // Luminous Mint Highlight

  // Tactical Squircle Radii
  static const double radiusCard = 24.0;
  static const double radiusHero = 28.0;
  static const double radiusPill = 36.0;

  // Soft Ambient Shadows
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF0F4A25).withValues(alpha: 0.05),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ];

  static List<BoxShadow> get floatingDockShadow => [
        BoxShadow(
          color: const Color(0xFF0A2E17).withValues(alpha: 0.12),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ];

  static List<BoxShadow> get glowButtonShadow => [
        BoxShadow(
          color: primary.withValues(alpha: 0.35),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ];

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: secondary,
        surface: surface,
        error: urgentRed,
      ),
      scaffoldBackgroundColor: background,
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      focusColor: primaryContainer.withValues(alpha: 0.65),
      hoverColor: primaryContainer.withValues(alpha: 0.35),
      splashColor: primaryContainer.withValues(alpha: 0.45),
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: border, width: 1.2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryDark,
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          minimumSize: const Size(64, 46),
          side: const BorderSide(color: border, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: border, width: 1.2),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: border, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primary, width: 1.8),
        ),
        labelStyle: const TextStyle(color: textSecondary, fontSize: 14),
        hintStyle: const TextStyle(color: textSecondary, fontSize: 14),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        elevation: 1,
        indicatorColor: primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: primary,
            );
          }
          return const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: textSecondary,
          );
        }),
      ),
    );
  }
}

class AppDropdownItem<T> {
  final T value;
  final String label;
  final Widget? leading;

  const AppDropdownItem({
    required this.value,
    required this.label,
    this.leading,
  });
}

/// Dropdown seragam dengan menu membulat, indikator pilihan hijau, dan ikon chevron modern.
class StyledDropdownFormField<T> extends StatelessWidget {
  final T? value;
  final List<AppDropdownItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final InputDecoration? decoration;
  final bool isDense;

  const StyledDropdownFormField({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.decoration,
    this.isDense = false,
  });

  @override
  Widget build(BuildContext context) {
    final selectedIndex = items.indexWhere((item) => item.value == value);
    final selectedItem = selectedIndex >= 0
        ? items[selectedIndex]
        : (items.isNotEmpty ? items.first : null);

    final baseDecoration = decoration ?? const InputDecoration();
    final effectiveDecoration = baseDecoration
        .applyDefaults(Theme.of(context).inputDecorationTheme)
        .copyWith(
          suffixIcon: baseDecoration.suffixIcon ??
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppTheme.primaryDark,
                size: 22,
              ),
        );

    return FormField<T>(
      initialValue: value,
      builder: (field) {
        return Builder(
          builder: (fieldContext) {
            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: (onChanged == null || items.isEmpty)
                  ? null
                  : () async {
                      final box = fieldContext.findRenderObject() as RenderBox?;
                      final overlay = Overlay.of(fieldContext).context.findRenderObject() as RenderBox?;
                      if (box == null || overlay == null) return;

                      final topLeft = box.localToGlobal(Offset.zero, ancestor: overlay);
                      final bottomRight = box.localToGlobal(
                        box.size.bottomRight(Offset.zero),
                        ancestor: overlay,
                      );
                      final position = RelativeRect.fromRect(
                        Rect.fromPoints(
                          Offset(topLeft.dx, bottomRight.dy + 6),
                          Offset(bottomRight.dx, bottomRight.dy + 6),
                        ),
                        Offset.zero & overlay.size,
                      );

                      final pickedIndex = await showMenu<int>(
                        context: fieldContext,
                        position: position,
                        elevation: 6,
                        shadowColor: AppTheme.primaryDark.withValues(alpha: 0.16),
                        color: AppTheme.surface,
                        surfaceTintColor: Colors.transparent,
                        constraints: BoxConstraints(
                          minWidth: box.size.width,
                          maxWidth: box.size.width,
                          maxHeight: 320,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: AppTheme.border, width: 1.2),
                        ),
                        items: List.generate(items.length, (index) {
                          final item = items[index];
                          final isSelected = item.value == value;
                          return PopupMenuItem<int>(
                            value: index,
                            height: isDense ? 42 : 46,
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: isDense ? 8 : 10,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppTheme.primaryContainer.withValues(alpha: 0.75)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                children: [
                                  if (item.leading != null) ...[
                                    item.leading!,
                                    const SizedBox(width: 10),
                                  ],
                                  Expanded(
                                    child: Text(
                                      item.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: isDense ? 13 : 14,
                                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                        color: isSelected ? AppTheme.primaryDark : AppTheme.textPrimary,
                                      ),
                                    ),
                                  ),
                                  if (isSelected) ...[
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      size: 18,
                                      color: AppTheme.primary,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        }),
                      );

                      if (pickedIndex != null && field.mounted) {
                        final picked = items[pickedIndex].value;
                        field.didChange(picked);
                        onChanged?.call(picked);
                      }
                    },
              child: InputDecorator(
                decoration: effectiveDecoration,
                isEmpty: selectedItem == null,
                child: selectedItem == null
                    ? const SizedBox.shrink()
                    : Row(
                        children: [
                          if (selectedItem.leading != null) ...[
                            selectedItem.leading!,
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Text(
                              selectedItem.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: isDense ? 13 : 14,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            );
          },
        );
      },
    );
  }
}

/// Membungkus dialog/bottom sheet agar TextEditingController selalu di-dispose
/// setelah animasi penutupan route selesai.
class DialogControllerScope extends StatefulWidget {
  final List<String> initialTexts;
  final Widget Function(BuildContext context, List<TextEditingController> controllers) builder;

  const DialogControllerScope({
    super.key,
    required this.initialTexts,
    required this.builder,
  });

  @override
  State<DialogControllerScope> createState() => _DialogControllerScopeState();
}

class _DialogControllerScopeState extends State<DialogControllerScope> {
  late final List<TextEditingController> _controllers = [
    for (final text in widget.initialTexts) TextEditingController(text: text),
  ];

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _controllers);
}
