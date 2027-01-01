# Changelog #

## 0.1.6 ##

- **Day Plan** in the side menu and next to **Move to today**: choose tasks for today from overdue ones and the ones without a date, and see whether they fit into **Task Rate**. One **Undo** returns all dates.
- The cat above the list is worried if overdue tasks and tasks for today do not fit.
- **Task Rate** and **Default Estimate** are the same on all devices if settings are shared. Update the application and `tasu` on all devices: previous versions show a warning about the table `[stats]`.

## 0.1.5 ##

- Projects and contexts in the side menu can be dragged: hold one of them. **Settings** has the alphabetical order and the one by the number of tasks.
- Tasks show Markdown: `**bold**`, `*italic*`, `~~struck~~`, `` `code` `` and `[title](https://dart.dev)`. The file does not change.
- The identifier on macOS, iOS and Linux is `io.github.alimektor.tasukami`. On macOS, settings of the previous version are not moved automatically.
- The icon on Windows is the cat.

## 0.1.4 ##

- Time can be typed in the 12-hour format: `time:6pm` and `time:6:30pm` become `time:18:00` and `time:18:30`.
- Wrong time in a typed task, such as `time:25:00`, is an error now, as a wrong date.

## 0.1.3 ##

- Several tasks can be added at once in **Quick Panel**: every line is a task, for example in a pasted list. One **Undo** removes all of them.
- After a due date is chosen, for one task or several selected ones, the choice of time opens. **Skip** changes only the date.
- **Estimate** has 5 minutes.
- Sorting, filters and changes of many tasks are faster in lists with thousands of tasks.

## 0.1.2 ##

- A list with thousands of tasks is much faster, for example when a task is completed: only visible sections are created.
- **Time** and **Estimate** can be changed for several selected tasks at once.
- Tasks stay selected after their date, time, priority, estimate, projects or contexts are changed, also after **Undo**. **Settings** → **Tasks** → **Advanced** → **Keep Selection** turns this off.

## 0.1.1 ##

- Any priority from A to Z can be chosen for a task.
- Dates in filters are the same as in new tasks: `due:sat`, `due before:fri`, `due:+1w`.
- A filter stays pinned and chosen if it is saved with the same name in another case.
- Errors of files are explained: `Cannot access TODO.txt: Permission denied`.
- New filters do not separate a comment in `config.toml` from its table.

## 0.1.0 ##

First release.

- Tasks of `TODO.txt` in sections, with gestures, selection of several tasks and undo. Completed ones are moved to `DONE.txt`.
- **Quick Panel** to write a task as text, and **Task Form** with all fields.
- **Smart Filter** and **Filter View**, saved and pinned filters. The last filter is remembered.
- Synchronization with a Git repository through SSH and HTTPS. Tasks changed on several devices are merged without conflicts.
- Saved filters for all devices in `tasukami.toml`.
- Calendar, statistics and workload, reminders.
- Light and dark themes of Catppuccin or own colors, 12 or 24-hour format of time.
- Layout for wide windows and keyboard shortcuts.
