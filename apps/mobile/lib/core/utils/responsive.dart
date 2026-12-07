import 'package:flutter/widgets.dart';

import '../theme/app_sizes.dart';

/// Phone vs tablet decisions in one place. shortestSide ≥ 600 → tablet
/// (matches the boilerplate's AppShell picker).
extension Responsive on BuildContext {
  bool get isTablet =>
      MediaQuery.sizeOf(this).shortestSide >= AppSizes.tabletBreakpoint;

  double get screenWidth => MediaQuery.sizeOf(this).width;

  /// Columns for a responsive grid (products, stats): 2 on phone, 3–4 on tablet.
  int gridColumns({int phone = 2, int tablet = 3}) => isTablet ? tablet : phone;
}

/// Centers and width-caps content so phone-shaped screens look right on tablets.
class ContentContainer extends StatelessWidget {
  const ContentContainer({
    super.key,
    required this.child,
    this.maxWidth = AppSizes.maxContentWidth,
    this.padding = const EdgeInsets.all(AppSpace.lg),
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
