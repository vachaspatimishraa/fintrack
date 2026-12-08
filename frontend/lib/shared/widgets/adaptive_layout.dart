import 'dart:ui' show DisplayFeature, DisplayFeatureType;
import 'package:flutter/material.dart';

/// Material 3 screen width classifications used across phone, foldable, and tablet UIs.
enum AdaptiveScreenClass {
  compact,
  medium,
  expanded,
}

/// Breakpoint utilities and dual-pane adaptive containers for responsive FinTrack screens.
class AdaptiveLayout extends StatelessWidget {
  static const double mediumBreakpoint = 600.0;
  static const double expandedBreakpoint = 840.0;

  final WidgetBuilder compact;
  final WidgetBuilder? medium;
  final WidgetBuilder expanded;

  const AdaptiveLayout({
    super.key,
    required this.compact,
    this.medium,
    required this.expanded,
  });

  static AdaptiveScreenClass classifyWidth(double width) {
    if (width >= expandedBreakpoint) return AdaptiveScreenClass.expanded;
    if (width >= mediumBreakpoint) return AdaptiveScreenClass.medium;
    return AdaptiveScreenClass.compact;
  }

  static DisplayFeature? findVerticalHinge(BuildContext context) {
    final features = MediaQuery.maybeDisplayFeaturesOf(context);
    if (features == null || features.isEmpty) return null;
    for (final feature in features) {
      if ((feature.type == DisplayFeatureType.hinge ||
              feature.type == DisplayFeatureType.fold) &&
          feature.bounds.height > feature.bounds.width) {
        return feature;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenClass = classifyWidth(constraints.maxWidth);
        switch (screenClass) {
          case AdaptiveScreenClass.expanded:
            return expanded(context);
          case AdaptiveScreenClass.medium:
            return (medium ?? compact)(context);
          case AdaptiveScreenClass.compact:
            return compact(context);
        }
      },
    );
  }
}

/// Renders [primary] and [secondary] side-by-side on wide screens/foldables and
/// delegates to [compactBuilder] on compact phone viewports.
class AdaptiveDualPane extends StatelessWidget {
  final Widget primary;
  final Widget secondary;
  final WidgetBuilder compactBuilder;
  final int primaryFlex;
  final int secondaryFlex;
  final double paneSpacing;
  final double breakpoint;

  const AdaptiveDualPane({
    super.key,
    required this.primary,
    required this.secondary,
    required this.compactBuilder,
    this.primaryFlex = 5,
    this.secondaryFlex = 7,
    this.paneSpacing = 20.0,
    this.breakpoint = AdaptiveLayout.expandedBreakpoint,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final hinge = AdaptiveLayout.findVerticalHinge(context);
        final isDualPane = constraints.maxWidth >= breakpoint || hinge != null;
        if (!isDualPane) {
          return compactBuilder(context);
        }

        final gap = hinge != null && hinge.bounds.width > paneSpacing
            ? hinge.bounds.width
            : paneSpacing;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: primaryFlex, child: primary),
            SizedBox(width: gap),
            Expanded(flex: secondaryFlex, child: secondary),
          ],
        );
      },
    );
  }
}

/// Centers [child] with a readable [maxWidth] on tablet and desktop viewports
/// while letting it occupy the full available width on compact screens.
class AdaptiveCenteredBody extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const AdaptiveCenteredBody({
    super.key,
    required this.child,
    this.maxWidth = 760.0,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SizedBox(
          width: double.infinity,
          child: child,
        ),
      ),
    );
  }
}
