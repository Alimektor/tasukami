# Tasukami / タスク神

> A task manager for Android, iOS and computers that keeps tasks in a `TODO.txt` file.

## Install on Android

Download `tasukami-<version>.apk` from [Releases](https://github.com/Alimektor/tasukami/releases) and open it. Android asks to allow installing from this source. The file `.sha256` next to it has its checksum. There are no automatic updates: a new version is installed in the same way, and tasks stay.

## New Tasks

The round button opens a panel with one field in the TODO.txt format and buttons for dates, a priority and other parts of a task. In `due:` and `t:`, words such as `tomorrow`, `sat` and `+3d` become dates, and `time:6pm` becomes `time:18:00`. **Settings → Tasks → Add Tasks With** replaces the panel with a form.

Every line in the panel is a task, so a whole list can be pasted at once. Then the buttons for dates, a priority, repetition and an estimate change all of its lines.

After a due date is chosen with a button, the application asks for time. **Skip** leaves only the date.

Markdown inside a line is shown in the list: `**bold**`, `*italic*`, `~~struck~~`, `` `code` `` and `[title](https://dart.dev)`. The file always has the text as it was typed.

## Filters

The field above the list searches tasks and filters them, similar to Todoist: `(today | overdue) & @work & !+home`. All conditions are described in [tasukami_core](https://pub.dev/packages/tasukami_core). Completed tasks are shown only if the filter contains `done` or `all`.

The order can be at the end of a filter: `@work sort by priority`, or `tomorrow sort by time` to see a day by hours. Then it is used instead of the one from **Sort**, and **Sort** changes the text of the filter.

A saved filter, project or context from the side menu stays chosen above the list, and the field searches only there: `overdue` and `@work` together are `overdue & @work`. The save button in the field saves both as one filter.

Saved filters are shared with `tasu` on desktop: they are in the `[filters]` table of `config.toml`. **Settings → Synchronization → Share Settings** moves them to `tasukami.toml` next to tasks, which is synchronized, so they are the same on all devices. Then **Task Rate** and **Default Estimate** of **Stats** are there too, in the table `[stats]`. A value set earlier on another device stays there until it is changed.

## Several Tasks

Hold a task to select it, then tap others. On a computer, use `Ctrl` and a click, or `Shift` and a click for a range. Selected tasks can be completed and deleted, and their date, time, priority, estimate, projects and contexts can be changed at once, with one **Undo**.

Tasks stay selected after a change. **Settings → Tasks → Advanced → Keep Selection** turns this off.

## Day Plan

**Day Plan** in the side menu, and the calendar button next to **Move to today**, show overdue tasks, tasks for today and tasks without a date. Choose what to do today: the page shows how much time it takes by `est:` and whether it fits into **Task Rate** from the settings of **Stats**. Overdue tasks are chosen from the start.

The button at the bottom changes `due:` of chosen tasks to today, with one **Undo**. Other tasks stay as they are.

If overdue tasks and tasks for today do not fit, the cat above the list is worried, and the text next to it says so.

## Settings

The look, gestures, reminders and other settings of the screens belong only to this application. Paths to files, saved filters and synchronization are in `config.toml`, so `tasu` uses them too. Comments and other settings there are kept.

## Synchronization

Tasks can be in your own Git repository, as in `tasu sync`, and both use the same settings. The application works with Git using [git2dart](https://pub.dev/packages/git2dart), so the `git` program is not necessary. Merging is in [tasukami_git](https://pub.dev/packages/tasukami_git).

- On desktop, the key for an SSH address is chosen in the settings or found by `ssh -G`. `ProxyCommand` and `ProxyJump` are not supported.
- On mobile, paste the text of a private key in the settings. It is kept in the secure storage of the system. The first time, compare the fingerprint of the server with the published one. iOS supports only the OpenSSH format of keys.
- An HTTPS address works with a token, which is kept in the secure storage of the system.
- On mobile, **Disconnect repository** in the settings removes the local repository, so another one can be connected. It can also delete tasks from the device. Tasks on the server do not change.
- Addresses that start with `http://` or `git://` are rejected, because they are not encrypted.

## Build

`mise run build` builds the application for the current OS, and `mise run build android` for Android.

If a build is broken, run `mise run clean`. It removes `build` with all ready builds and caches of this project, but not the settings in `android`, so there is no need to delete that directory.

## Versions

1. `mise run upbuild`, `upminor` or `upmajor` raises the version in `pubspec.yaml` and `lib/version.dart`. The number after `+` grows every time, as Google Play requires.
2. Describe the version in [CHANGELOG.md](CHANGELOG.md), commit and push.
3. `mise run tag` creates a tag such as `v0.1.0` and pushes it.

## Release for Android

A release is signed with a key that is outside of the repository. Without it, `mise run build android` signs with the debug key: such a build works, but cannot be published.

1. Create the key once, and keep a copy of the file and its passwords. `keytool` is a part of Java, which Android Studio also has. Its directory is first in `PATH`, because `/usr/bin/keytool` of macOS does not work without a separate Java:

    ```bash
    mkdir -p ~/keys
    export PATH="/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin:${PATH}"
    keytool -genkeypair -v -keystore ~/keys/tasukami-upload.jks -alias upload -keyalg RSA -keysize 4096 -validity 10000
    ```

2. Write in `~/.gradle/gradle.properties`:

    ```properties
    tasukamiStoreFile=/absolute/path/to/tasukami-upload.jks
    tasukamiStorePassword=...
    tasukamiKeyAlias=upload
    tasukamiKeyPassword=...
    ```

3. Raise the version, see [Versions](#versions).
4. Build `build/app/outputs/bundle/release/app-release.aab` for Google Play, or `build/github/tasukami-<version>.apk` and its checksum for a [release on GitHub](https://github.com/Alimektor/tasukami/releases):

    ```bash
    mise run build google-play
    mise run build github
    ```

5. After the tag is pushed, create a draft release on GitHub with the APK, its checksum and the text of the version from `CHANGELOG.md`. It needs `gh` (`gh auth login` once). Check the draft and publish it on GitHub:

    ```bash
    mise tag
    mise release
    ```

Android installs an update only if it has the same key, so never lose it.

The first build also compiles Git libraries with memory pages of 16 KB by `tool/build_git_libraries.sh`: the ones in `git2dart_binaries` are for 4 KB. It needs NDK 28.2.13676358 and CMake from Android Studio.

## Design

Colors are from [Catppuccin](https://catppuccin.com/palette): Mocha in the dark theme and Latte in the light one. The rules are in [DESIGN.md](DESIGN.md).

The icon is drawn from the same cat as in the application: `tool/make_icons.sh`.

## License

Copyright (C) 2025-2026 Alimektor

[AGPL-3.0-or-later](LICENSE). Licenses of libraries are in **Settings → About → Licenses**.
