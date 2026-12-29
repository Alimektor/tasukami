# Design

## Character

Cozy, soft and calm. Cats are an accent, not a background.

## Colors: Catppuccin

- Dark theme: Mocha. Light theme: Latte. Follows the system.
- Primary: Mauve, secondary: Pink, tertiary: Teal, error: Red.
- Priorities: A is Red, B is Peach, C is Blue, others are Overlay.
- `lib/catppuccin.dart` is the only file with hex values, and only
  `lib/app_theme.dart` and the icon script use it. Widgets take colors from
  `Theme.of(context).colorScheme` or `PriorityColors`.
- Color is never the only signal: a priority also has its letter.

## Shape and spacing

- Spacing: 4 / 8 / 16 / 24 / 32
- Corners: cards 20, buttons and fields 16
- No shadows: use different surface tones
- Content is at most 640 wide

## Navigation and settings

- Tabs are in the bottom menu. A tab without a visible label still has it for
  screen readers and in a tooltip.
- Settings are described in `lib/settings/app_settings.dart`, and menus in
  `lib/settings/settings_menu.dart`. Rare ones go to `advanced`.

## Cats

- Where: header, empty list, loading, errors, application icon.
- The checkbox is a paw print. This is the signature of the application.
- The user can hide cats. The paw checkbox stays.
- Where not: edit form, dialogs, confirmations.
- Style: flat, drawn in code by `Cat`, one color plus lines.
- The mood has a meaning: awake (there are tasks), happy (all are done),
  asleep (no tasks), worried (an error).

## Text

- Short and plain. A cat may be mentioned, but the message must be clear
  without it. Errors say what went wrong, without jokes.
- All texts of screens are in `lib/l10n/app_en.arb`. After a change, run
  `flutter gen-l10n`.
