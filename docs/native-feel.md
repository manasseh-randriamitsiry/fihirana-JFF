# Native feel and motion (iOS 26 / macOS 26)

## Scope

Make the app feel native through motion and control behaviour. **No Liquid Glass
and no backdrop blur**: the blur layer is heavy on the low-end devices this app
ships to, so the native feel comes from timing, shape, touch and transition
instead of from a translucent material.

## Rules

- One motion language. Durations, curves and scales come from `AppScale`; a raw
  number in a widget is a defect.
- A control gathers under the finger and springs back on release. It never
  throws a ripple.
- A pointer that rests on a control lifts it a hair (macOS). Touch has no hover,
  so the same code is inert on a phone.
- Colour feedback is animated, not switched: hover and press both travel through
  the same short fade.
- A glyph that has an opposite (play/pause, favourite/not) crossfades and scales
  into its replacement instead of snapping.
- A pushed page slides in from the trailing edge and can be dragged back from the
  leading edge. The gesture travels with the animation.
- Sheets leave the edge on the iOS curve and settle; they never snap.
- Reduced-motion and high-contrast users keep every state change, only the
  travel is suppressed.
- No new separator lines. Depth still comes from paper steps, rules and corners.

## Work

1. `AppScale`: add hover scale, hover duration, press tint and the glyph-swap
   duration.
2. `AppPressable`: animate the fill (hover and press), lift on hover, keep the
   spring release, and honour reduced motion. This is the single press language
   for every button, icon target and back affordance.
3. `AppButton` / `AppIconButton`: crossfade and scale between label and spinner,
   and between a glyph and its opposite.
4. `AppPageTransitionBuilder`: delegate to the platform Cupertino transition so
   the leading-edge back gesture is part of the push.
5. Use `showAppSheet` / one sheet animation style everywhere a modal sheet rises.
6. Put icon rows and player transport on `AppIconButton` so the press language
   reaches the most-used controls in the app.
7. Regenerate the goldens and run the full suite.

## Out of scope

- Backdrop filters, blur, glass layers, and translucent chrome.
- Content rows and cards (they stay paper).
- New separators, hairlines or decorative lines.
