# Design

## Character

Cozy, soft and calm. Cats are an accent, not a background.

## Colors: Catppuccin

- Dark theme: Mocha. Light theme: Latte. Follows the system.
- Primary: Mauve, secondary: Pink, tertiary: Teal, error: Red. The user can
  choose another dark palette and another primary color.
- `lib/style/` has colors of the user. Colors that are not set are mixed from
  the background and the text, or taken from Catppuccin.
- If a primary color is hard to read on the background, the theme makes it
  closer to the color of the text. The contrast is at least 4.5:1.
- Priorities: A is Red, B is Peach, C is Green, D is Blue, others are
  Overlay.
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
- From a width of 840, both menus are always open at the left side.
- Saved filters, projects, contexts, the day plan, the archive and the state
  of synchronization are in the side menu. Its button has a dot after an error.
- There is one filter, and it is text. Checkboxes write this text, and are
  disabled if they can not show it.
- The calendar shows a day below the grid. Dots are tasks, empty dots are
  future repetitions. A new task is for the chosen day. The number of done
  tasks is next to the date.
- In the chart, time that fits is Teal, and time above the limit is Red with a
  label. Mauve and Red are too similar in the dark theme.
- The filter field is as wide as the list. Buttons are above it, in one line
  with the number of tasks.
- A long tap starts selecting tasks. Then actions replace the search field.
  Nine buttons are narrower on a phone, so that the number always fits.
- Settings are described in `lib/settings/app_settings.dart`, and menus in
  `lib/settings/settings_menu.dart`. Rare ones go to `advanced`.

## Tasks

- New tasks are added with the round button, in the quick panel or the form.
  Every line in the panel is a task, and the button shows how many: "Add 3".
- A choice of a due date opens the choice of time. Its button is "Skip", not
  "Cancel", because the date is set anyway.
- A task has two layouts: compact (one or two rows of details) and detailed
  (a row for each kind). A long text takes up to three lines.
- A section has a line above and a bold title in the main color, Red for
  overdue tasks. The title is larger than texts of tasks.
- Sections depend on the order. Overdue tasks are in one section at the top,
  completed ones at the bottom.
- What gestures do is chosen in the settings. Everything can also be done
  without them.
- After every change there is a message with "Undo". Changes of several tasks
  have one.
- A completed task stays in its place for a second. The paw is filled, the
  phone vibrates. Paws over the screen are only for those who turn them on.
- Everything on the main page can be done with the keyboard. The chosen task
  has a border. Tooltips show keys on a computer.
- Without animations in the system there are none here.

## Notifications

- Only what the user asked for: tasks with time and the morning summary.
- The permission is asked when it is needed for the first time, never at the
  start. If it is refused, the settings explain what to do.

## Cats

- Where: header, empty list, loading, errors, application icon.
- In the header the cat is small, in one low line with the number of tasks:
  the space of a phone is for tasks.
- The checkbox is a paw print. This is the signature of the application.
- The user can hide cats. The paw checkbox stays.
- Where not: edit form, dialogs, confirmations.
- Style: flat, drawn in code by `Cat`, one color plus lines.
- The mood has a meaning: awake (there are tasks), happy (all are done, or
  all for today), asleep (no tasks), worried (an error, or overdue tasks and
  the ones for today take more time than Task Rate).

## First start

- There is no tour. If there is no file with tasks, the list has examples that
  teach by doing. They are never sent to a server.

## Text

- Short and plain. A cat may be mentioned, but the message must be clear
  without it. Errors say what went wrong, without jokes.
- All texts of screens are in `lib/l10n/app_en.arb`. After a change, run
  `flutter gen-l10n`.
