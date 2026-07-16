## 1.0.1

* Fixed the post meta text (author and date), which used a hard-coded dark
  color that was unreadable in dark mode; it now follows the theme.
* Chip colors now adapt to light and dark themes, lightening the text and
  strengthening the background tint on dark surfaces.
* Fixed HTML body block elements (headings and paragraphs) rendering on the
  same line; they now break onto separate lines.
* Added code styling via `codeStyle` and `codeBlockDecoration`, and code blocks
  now span the full available width.

## 1.0.0

Initial release.

* `UpdatifyWidget` for displaying a project's updates fetched from the Updatify API.
* `showUpdatifyDialog` helper for presenting updates in a dialog, with a
  `borderRadius` option for rounding the dialog corners.
* Customizable post appearance via `UpdatifyPostDecoration` (header, title,
  image, body, and chip styling).
* Four post types (update, announcement, bug fix, and feature highlight), each
  with a distinct, per-type customizable chip color (`chipColors`).
* Markdown post bodies with tappable links that open in the device's browser.
* Hero images cached to disk via `cached_network_image`.
* Injectable `UpdatifyService` (accepts a custom `http.Client`) for testing and
  custom networking.
