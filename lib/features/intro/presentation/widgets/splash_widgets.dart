import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fihirana/app/theme/color_controller.dart';
import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';

class SplashCardWidget extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final Color? color;

  const SplashCardWidget({
    super.key,
    required this.child,
    this.padding,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colorController = Get.find<ColorController>();
    return Container(
      padding: padding ?? const EdgeInsets.all(AppScale.space24),
      decoration: BoxDecoration(
        color: color ??
            colorController.backgroundColor.value.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(AppScale.radiusFloat),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

// Alias for backward compatibility
class IntroCardWidget extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final Color? color;

  const IntroCardWidget({
    super.key,
    required this.child,
    this.padding,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SplashCardWidget(
      key: key,
      padding: padding,
      color: color,
      child: child,
    );
  }
}

class FeatureItemWidget extends StatelessWidget {
  final IconData icon;
  final String text;

  const FeatureItemWidget({
    super.key,
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final colorController = Get.find<ColorController>();
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(AppScale.space12),
          decoration: BoxDecoration(
            color: colorController.primaryColor.value.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppScale.radiusRow),
          ),
          child: Icon(
            icon,
            color: colorController.primaryColor.value,
            size: 24,
          ),
        ),
        const SizedBox(width: AppScale.space16),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 15,
              color: colorController.textColor.value.withValues(alpha: 0.8),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class AgreementItemWidget extends StatelessWidget {
  final String text;

  const AgreementItemWidget({
    super.key,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // A term is something the reader is agreeing to, so the mark says
        // "this is one of them" instead of a coloured dot that carries nothing.
        Padding(
          padding: const EdgeInsets.only(top: AppScale.space4),
          child: Icon(Icons.check_rounded,
              size: AppScale.iconSm, color: s.accent),
        ),
        const SizedBox(width: AppScale.space12),
        Expanded(
          child: Text(
            text,
            style:
                Theme.of(context).textTheme.bodyLarge?.copyWith(color: s.ink2),
          ),
        ),
      ],
    );
  }
}
