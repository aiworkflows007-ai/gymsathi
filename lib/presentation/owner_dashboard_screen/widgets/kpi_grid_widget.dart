import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../theme/app_theme.dart';

class KpiGridWidget extends StatefulWidget {
  final Map<String, dynamic> kpiData;
  final bool isTablet;

  const KpiGridWidget({
    required this.kpiData,
    required this.isTablet,
    super.key,
  });

  @override
  State<KpiGridWidget> createState() => _KpiGridWidgetState();
}

class _KpiGridWidgetState extends State<KpiGridWidget>
    with TickerProviderStateMixin {
  late List<AnimationController> _controllers;
  late List<Animation<double>> _animations;

  final List<Map<String, dynamic>> _kpiDefs = [
    {
      'key': 'totalMembers',
      'label': 'Total Members',
      'icon': Icons.people_rounded,
      'iconBg': Color(0xFFECEAFB),
      'iconColor': AppTheme.primary,
      'isRupee': false,
      'isAlert': false,
    },
    {
      'key': 'activeMembers',
      'label': 'Active',
      'icon': Icons.check_circle_rounded,
      'iconBg': AppTheme.successContainer,
      'iconColor': AppTheme.success,
      'isRupee': false,
      'isAlert': false,
    },
    {
      'key': 'expiringThisWeek',
      'label': 'Expiring This Week',
      'icon': Icons.schedule_rounded,
      'iconBg': AppTheme.warningContainer,
      'iconColor': AppTheme.warning,
      'isRupee': false,
      'isAlert': true,
    },
    {
      'key': 'expiredMembers',
      'label': 'Expired',
      'icon': Icons.cancel_rounded,
      'iconBg': AppTheme.errorContainer,
      'iconColor': AppTheme.error,
      'isRupee': false,
      'isAlert': true,
    },
    {
      'key': 'pendingFees',
      'label': 'Pending Fees',
      'icon': Icons.account_balance_wallet_rounded,
      'iconBg': AppTheme.pendingContainer,
      'iconColor': AppTheme.pendingColor,
      'isRupee': true,
      'isAlert': true,
    },
    {
      'key': 'todayCheckins',
      'label': "Today's Check-ins",
      'icon': Icons.how_to_reg_rounded,
      'iconBg': Color(0xFFE0F2FE),
      'iconColor': Color(0xFF0284C7),
      'isRupee': false,
      'isAlert': false,
    },
  ];

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(
      _kpiDefs.length,
      (i) => AnimationController(
        vsync: this,
        duration: Duration(milliseconds: 600 + (i * 80)),
      ),
    );
    _animations = _controllers.map((c) {
      return Tween<double>(
        begin: 0,
        end: 1,
      ).animate(CurvedAnimation(parent: c, curve: Curves.easeOutCubic));
    }).toList();

    for (int i = 0; i < _controllers.length; i++) {
      Future.delayed(Duration(milliseconds: i * 60), () {
        if (mounted) _controllers[i].forward();
      });
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  String _formatValue(dynamic value, bool isRupee) {
    if (isRupee) {
      final num = value as int;
      if (num >= 100000) {
        return '₹${(num / 100000).toStringAsFixed(1)}L';
      } else if (num >= 1000) {
        return '₹${(num / 1000).toStringAsFixed(1)}K';
      }
      return '₹$num';
    }
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    final crossAxisCount = widget.isTablet ? 3 : 2;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: widget.isTablet ? 1.4 : 1.5,
      ),
      itemCount: _kpiDefs.length,
      itemBuilder: (context, index) {
        final def = _kpiDefs[index];
        final value = widget.kpiData[def['key']];
        final isAlert = def['isAlert'] as bool;

        return AnimatedBuilder(
          animation: _animations[index],
          builder: (context, child) => Opacity(
            opacity: _animations[index].value,
            child: Transform.translate(
              offset: Offset(0, 12 * (1 - _animations[index].value)),
              child: child,
            ),
          ),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isAlert && value > 0
                  ? (def['iconBg'] as Color).withAlpha(102)
                  : AppTheme.surfaceLight,
              borderRadius: BorderRadius.circular(16),
              border: isAlert && value > 0
                  ? Border.all(
                      color: (def['iconColor'] as Color).withAlpha(77),
                      width: 1,
                    )
                  : null,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.textPrimary.withAlpha(13),
                  blurRadius: 12,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: def['iconBg'] as Color,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    def['icon'] as IconData,
                    size: 18,
                    color: def['iconColor'] as Color,
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: (value as num).toDouble()),
                      duration: Duration(milliseconds: 800 + index * 50),
                      curve: Curves.easeOutCubic,
                      builder: (context, animVal, _) {
                        final displayVal = def['isRupee'] as bool
                            ? _formatValue(animVal.round(), true)
                            : animVal.round().toString();
                        return Text(
                          displayVal,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: def['iconColor'] as Color,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 2),
                    Text(
                      def['label'] as String,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
