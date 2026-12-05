import 'package:flutter/cupertino.dart'
    show CupertinoIcons, CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:fihirana/core/design_system/app_scale.dart';
import 'package:fihirana/core/design_system/app_surfaces.dart';

/// A button is a capsule: the shape macOS and iOS give the control a finger
/// aims at. The icon target folds the same capsule into a circle.
const BorderRadius _capsule =
    BorderRadius.all(Radius.circular(AppScale.radiusPill));

/// The touch controls of the system: buttons, icon targets and the back
/// affordance.
///
/// They follow the same rule as every other surface — a corner, a paper step,
/// a hairline — and take their feedback from the platform: a button gathers
/// under the finger, it does not throw a ripple. The scale and the fade are the
/// only motion a press is allowed; a hover is a quiet step in paper.

/// A press-aware surface. It is the single place a press animation lives, so a
/// button, an icon target and a back affordance all feel the same.
class AppPressable extends StatefulWidget {
  const AppPressable({
    super.key,
    required this.child,
    required this.onPressed,
    this.backgroundColor,
    this.borderRadius,
    this.padding = EdgeInsets.zero,
    this.pressedScale = AppScale.pressScale,
    this.pressedColor,
    this.hoverScale = AppScale.hoverScale,
    this.enableHover = true,
    this.haptic = true,
    this.semanticLabel,
    this.enabled = true,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final Color? backgroundColor;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry padding;

  /// How far the control gathers. An icon target can gather a little more than
  /// a wide button without looking like it jumped.
  final double pressedScale;

  /// The fill the control takes on under a finger. When omitted, it is mixed
  /// from its own fill; a transparent control takes the press film instead.
  final Color? pressedColor;

  /// How far a resting pointer lifts the control. Set to 1 to disable the lift.
  final double hoverScale;
  final bool enableHover;

  final bool haptic;
  final String? semanticLabel;
  final bool enabled;

  @override
  State<AppPressable> createState() => _AppPressableState();
}

class _AppPressableState extends State<AppPressable>
    with TickerProviderStateMixin {
  // The press is a spring: the control gathers at once and settles back with a
  // small overshoot, which is what separates a platform control from a linear
  // fade. The release runs through [AppScale.easeSpring], so letting go is not
  // the press played backwards.
  late final AnimationController _gather = AnimationController(
    vsync: this,
    duration: AppScale.durPress,
    reverseDuration: AppScale.durSpring,
  );

  // A pointer that rests on the control lifts it a hair and fades in the same
  // film the press uses. On a phone this controller never leaves zero.
  late final AnimationController _hover = AnimationController(
    vsync: this,
    duration: AppScale.durHover,
  );

  // The fill and the scale read both controllers, so they are driven together.
  late final Listenable _motion =
      Listenable.merge(<Listenable>[_gather, _hover]);

  @override
  void dispose() {
    _gather.dispose();
    _hover.dispose();
    super.dispose();
  }

  void _setPressed(bool pressed) {
    if (pressed) {
      _gather.animateTo(
        1,
        duration: AppScale.durPress,
        curve: AppScale.easeOut,
      );
    } else {
      _gather.animateTo(
        0,
        duration: AppScale.durSpring,
        curve: AppScale.easeSpring,
      );
    }
  }

  void _setHover(bool hovering) {
    if (!widget.enableHover) return;
    _hover.animateTo(
      hovering ? 1 : 0,
      duration: AppScale.durHover,
      curve: AppScale.easeOut,
    );
  }

  void _handleTap() {
    if (widget.haptic) HapticFeedback.lightImpact();
    widget.onPressed?.call();
  }

  /// The colour a control takes on under a finger. A filled control deepens
  /// toward its own light or dark; a transparent one lays down the press film.
  Color _pressedFill(Color base, AppSurfaces s) {
    if (widget.pressedColor != null) return widget.pressedColor!;
    if (base.a == 0) return s.pressed;
    final Color toward = base.computeLuminance() < 0.5 ? s.paper : s.ink;
    return Color.alphaBlend(
        toward.withValues(alpha: AppScale.pressTint), base);
  }

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final bool enabled = widget.enabled && widget.onPressed != null;
    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final BorderRadius radius =
        widget.borderRadius ?? BorderRadius.circular(AppScale.radiusControl);
    final Color base = widget.backgroundColor ?? Colors.transparent;
    final Color pressed = _pressedFill(base, s);

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      child: AnimatedBuilder(
        animation: _motion,
        // The content is built once; only the fill and the transform travel.
        child: Padding(padding: widget.padding, child: widget.child),
        builder: (BuildContext context, Widget? child) {
          final double press = _gather.value;
          final double hover =
              (!reduceMotion && widget.enableHover) ? _hover.value : 0;
          // Hover travels half the way to the press fill, so the two states are
          // a ladder rather than a jump.
          final double amount = press > hover * 0.5 ? press : hover * 0.5;
          final double scale = reduceMotion
              ? 1
              : 1 +
                  (widget.hoverScale - 1) * hover * (1 - press) -
                  (1 - widget.pressedScale) * press;
          return Transform.scale(
            scale: scale,
            child: Material(
              color: Color.lerp(base, pressed, amount),
              borderRadius: radius,
              clipBehavior: Clip.antiAlias,
              animationDuration: Duration.zero,
              child: InkWell(
                onTap: enabled ? _handleTap : null,
                onHighlightChanged: enabled ? _setPressed : null,
                onHover: enabled ? _setHover : null,
                canRequestFocus: enabled,
                borderRadius: radius,
                // The fill itself is animated above; the ink is only a focus
                // ring now.
                hoverColor: Colors.transparent,
                focusColor: s.focus.withValues(alpha: 0.18),
                highlightColor: Colors.transparent,
                // A platform button dims; it does not ripple.
                splashFactory: NoSplash.splashFactory,
                child: child,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The dress a button wears. [filled] is the one action a screen is for;
/// [tinted] is a secondary action in the accent's own wash; [gray] is a quiet
/// utility action; [plain] is a label that acts; [destructive] is the action
/// that removes something; [outlined] is a quiet action that needs an edge.
enum AppButtonTone { filled, tinted, gray, plain, destructive, outlined }

enum AppButtonSize { small, medium, large }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.tone = AppButtonTone.filled,
    this.size = AppButtonSize.medium,
    this.icon,
    this.leading,
    this.isLoading = false,
    this.expanded = false,
    this.autofocus = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonTone tone;
  final AppButtonSize size;

  /// An icon in the button's own ink, placed before the label.
  final IconData? icon;

  /// A brand mark or any other widget that cannot be expressed as an icon.
  final Widget? leading;

  final bool isLoading;
  final bool expanded;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool enabled = onPressed != null;
    final bool tappable = enabled && !isLoading;
    final _ButtonDress dress = _dress(s, scheme, enabled);

    final double height = switch (size) {
      AppButtonSize.small => AppScale.control,
      AppButtonSize.medium => AppScale.button,
      AppButtonSize.large => AppScale.buttonLarge,
    };
    final double horizontal = switch (size) {
      AppButtonSize.small => AppScale.space16,
      AppButtonSize.medium => AppScale.space24,
      AppButtonSize.large => AppScale.space40,
    };
    final double iconSize = switch (size) {
      AppButtonSize.small => AppScale.iconSm,
      AppButtonSize.medium => AppScale.iconMd,
      AppButtonSize.large => AppScale.iconLg,
    };
    final TextStyle textStyle = switch (size) {
      AppButtonSize.small => (type.labelMedium ?? const TextStyle())
          .copyWith(fontWeight: FontWeight.w700),
      AppButtonSize.medium => (type.labelLarge ?? const TextStyle())
          .copyWith(fontWeight: FontWeight.w700),
      AppButtonSize.large => (type.bodyLarge ?? const TextStyle())
          .copyWith(fontWeight: FontWeight.w700),
    };

    final bool reduceMotion =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final Widget content = AnimatedSwitcher(
      duration: reduceMotion ? Duration.zero : AppScale.durSwap,
      switchInCurve: AppScale.easeOut,
      switchOutCurve: AppScale.easeIn,
      transitionBuilder: (Widget child, Animation<double> animation) =>
          FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(
            begin: AppScale.contentSwapScale,
            end: 1,
          ).animate(animation),
          child: child,
        ),
      ),
      child: isLoading
          ? SizedBox(
              key: const ValueKey<String>('loading'),
              width: iconSize,
              height: iconSize,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(dress.ink),
              ),
            )
          : Row(
              key: const ValueKey<String>('label'),
              mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (leading != null) ...[
                  leading!,
                  const SizedBox(width: AppScale.space8),
                ] else if (icon != null) ...[
                  Icon(icon, size: iconSize, color: dress.ink),
                  const SizedBox(width: AppScale.space8),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: textStyle.copyWith(color: dress.ink),
                  ),
                ),
              ],
            ),
    );

    final Widget button = AppPressable(
      onPressed: tappable ? onPressed : null,
      backgroundColor: dress.fill,
      borderRadius: _capsule,
      padding: EdgeInsets.symmetric(horizontal: horizontal),
      enabled: tappable,
      semanticLabel: label,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: height,
          minWidth: AppScale.space96,
        ),
        child: Center(child: content),
      ),
    );

    final Widget framed = dress.border == null
        ? button
        : DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: _capsule,
              border:
                  Border.all(color: dress.border!, width: AppScale.ruleHair),
            ),
            child: button,
          );

    if (autofocus) {
      return Focus(autofocus: true, child: framed);
    }
    return expanded ? SizedBox(width: double.infinity, child: framed) : framed;
  }

  _ButtonDress _dress(AppSurfaces s, ColorScheme scheme, bool enabled) {
    if (!enabled) {
      final bool onPaper = tone == AppButtonTone.filled ||
          tone == AppButtonTone.tinted ||
          tone == AppButtonTone.gray;
      return _ButtonDress(
        fill: onPaper ? s.paper3 : Colors.transparent,
        ink: s.muted,
        border: tone == AppButtonTone.outlined ? s.rule : null,
      );
    }
    return switch (tone) {
      AppButtonTone.filled => _ButtonDress(fill: s.accent, ink: s.onAccent),
      AppButtonTone.tinted => _ButtonDress(fill: s.accentSoft, ink: s.accent),
      AppButtonTone.gray => _ButtonDress(fill: s.paper3, ink: s.ink),
      AppButtonTone.plain =>
        _ButtonDress(fill: Colors.transparent, ink: s.accent),
      AppButtonTone.destructive =>
        _ButtonDress(fill: Colors.transparent, ink: scheme.error),
      AppButtonTone.outlined =>
        _ButtonDress(fill: Colors.transparent, ink: s.ink, border: s.rule),
    };
  }
}

class _ButtonDress {
  const _ButtonDress({required this.fill, required this.ink, this.border});

  final Color fill;
  final Color ink;
  final Color? border;
}

/// The icon target: the same press language as a button, in a circle or a
/// quiet square. A tooltip is the label when the glyph cannot speak.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.filled = false,
    this.size = AppScale.hitTarget,
    this.iconSize = AppScale.iconLg,
    this.foregroundColor,
    this.autofocus = false,
    this.isLoading = false,
    this.haptic = true,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  /// A filled target is the accent itself; a plain one sits on the page.
  final bool filled;

  final double size;
  final double iconSize;
  final Color? foregroundColor;
  final bool autofocus;
  final bool isLoading;
  final bool haptic;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final bool enabled = onPressed != null;
    final bool tappable = enabled && !isLoading;
    final Color ink =
        enabled ? (filled ? s.onAccent : (foregroundColor ?? s.ink)) : s.muted;
    final Widget target = AppPressable(
      onPressed: tappable ? onPressed : null,
      backgroundColor:
          filled ? (enabled ? s.accent : s.paper3) : Colors.transparent,
      borderRadius: BorderRadius.circular(AppScale.radiusPill),
      pressedScale: AppScale.pressScaleSmall,
      enabled: tappable,
      haptic: haptic,
      semanticLabel: tooltip,
      child: SizedBox(
        width: size,
        height: size,
        child: Center(
          // A glyph that has an opposite (play/pause, favourite/not) travels
          // into its replacement instead of snapping.
          child: AnimatedSwitcher(
            duration: MediaQuery.maybeDisableAnimationsOf(context) ?? false
                ? Duration.zero
                : AppScale.durSwap,
            switchInCurve: AppScale.easeOut,
            switchOutCurve: AppScale.easeIn,
            transitionBuilder: (Widget child, Animation<double> animation) =>
                FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(
                  begin: AppScale.glyphSwapScale,
                  end: 1,
                ).animate(animation),
                child: child,
              ),
            ),
            child: isLoading
                ? SizedBox(
                    key: const ValueKey<String>('loading'),
                    width: iconSize,
                    height: iconSize,
                    child: CircularProgressIndicator(
                      strokeWidth: AppScale.ruleBar,
                      valueColor: AlwaysStoppedAnimation<Color>(ink),
                    ),
                  )
                : Icon(icon,
                    key: ValueKey<IconData>(icon), size: iconSize, color: ink),
          ),
        ),
      ),
    );

    final Widget focused =
        autofocus ? Focus(autofocus: true, child: target) : target;
    return tooltip == null
        ? focused
        : Tooltip(message: tooltip!, child: focused);
  }
}

/// The way back: a chevron and, when there is room, the name of where it goes.
/// It is the affordance a push is expected to leave behind, on every platform.
class AppBackButton extends StatelessWidget {
  const AppBackButton({super.key, this.label, this.onPressed});

  final String? label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final AppSurfaces s = AppSurfaces.of(context);
    final TextTheme type = Theme.of(context).textTheme;
    return AppPressable(
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
      borderRadius: BorderRadius.circular(AppScale.radiusControl),
      padding: const EdgeInsets.symmetric(
          horizontal: AppScale.space8, vertical: AppScale.space8),
      haptic: false,
      semanticLabel:
          label ?? MaterialLocalizations.of(context).backButtonTooltip,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CupertinoIcons.chevron_back,
              size: AppScale.iconLg, color: s.ink),
          if (label != null) ...[
            const SizedBox(width: AppScale.space2),
            Flexible(
              child: Text(
                label!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: type.bodyMedium?.copyWith(color: s.ink),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The platform page transition: the pushed page slides in from the trailing
/// edge while the page underneath drifts a third of the way and dims. The
/// leading-edge drag returns, which is the gesture a pushed page owes a finger.
///
/// It delegates to the platform's own Cupertino builder rather than painting
/// [CupertinoPageTransition] directly: the builder also installs the
/// leading-edge back gesture, so the animation and the finger travel together.
class AppPageTransitionBuilder extends PageTransitionsBuilder {
  const AppPageTransitionBuilder();

  @override
  Duration get transitionDuration => AppScale.durPage;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return const CupertinoPageTransitionsBuilder().buildTransitions<T>(
      route,
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }
}

/// The one map of page transitions: every platform gets the same push, so the
/// app feels the same on a phone, a tablet and the web.
const PageTransitionsTheme appPageTransitionsTheme = PageTransitionsTheme(
  builders: <TargetPlatform, PageTransitionsBuilder>{
    TargetPlatform.android: AppPageTransitionBuilder(),
    TargetPlatform.iOS: AppPageTransitionBuilder(),
    TargetPlatform.macOS: AppPageTransitionBuilder(),
    TargetPlatform.windows: AppPageTransitionBuilder(),
    TargetPlatform.linux: AppPageTransitionBuilder(),
    TargetPlatform.fuchsia: AppPageTransitionBuilder(),
  },
);

/// The one motion a sheet uses: it leaves the edge on the iOS curve and settles
/// instead of snapping. A sheet that brings its own surface passes this to
/// `showModalBottomSheet`; everything else uses [showAppSheet].
const AnimationStyle appSheetAnimationStyle = AnimationStyle(
  duration: AppScale.durSheet,
  reverseDuration: AppScale.durShort,
  curve: AppScale.easeIos,
  reverseCurve: AppScale.easeIn,
);

/// A modal sheet that rises the way an iOS sheet does: a short travel, a settle
/// instead of a snap. Screens call this instead of `showModalBottomSheet` so
/// the motion is declared once. A sheet that brings its own surface passes
/// [backgroundColor] explicitly; otherwise the theme's paper carries it.
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool useSafeArea = true,
  bool isDismissible = true,
  bool enableDrag = true,
  bool showDragHandle = false,
  Color? backgroundColor,
  ShapeBorder? shape,
  Clip? clipBehavior,
  BoxConstraints? constraints,
  AnimationStyle? sheetAnimationStyle = appSheetAnimationStyle,
}) {
  return showModalBottomSheet<T>(
    context: context,
    builder: builder,
    isScrollControlled: isScrollControlled,
    useSafeArea: useSafeArea,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    showDragHandle: showDragHandle,
    backgroundColor: backgroundColor,
    shape: shape,
    clipBehavior: clipBehavior,
    constraints: constraints,
    sheetAnimationStyle: sheetAnimationStyle,
  );
}
