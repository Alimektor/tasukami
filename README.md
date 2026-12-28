# Tasukami / タスク神

> A TODO.txt-compliant task manager with a plugin system for extending functionality.

## Filters

The field above the list searches tasks and filters them, similar to Todoist: `(today | overdue) & @work & !+home`. All conditions are described in [tasukami_core](https://pub.dev/packages/tasukami_core). Completed tasks are shown only if the filter contains `done` or `all`.

Saved filters are shared with `tasu` on desktop: they are in the `[filters]` table of `config.toml`.
