## 1.0.0

Initial release.

* `UpdatifyWidget` for displaying a project's updates fetched from the Updatify API.
* `showUpdatifyDialog` helper for presenting updates in a dialog, with a
  `borderRadius` option for rounding the dialog corners.
* Customizable post appearance via `UpdatifyPostDecoration` (header, title,
  image, body, and chip styling).
* Markdown post bodies with tappable links that open in the device's browser.
* Hero images cached to disk via `cached_network_image`.
* Injectable `UpdatifyService` (accepts a custom `http.Client`) for testing and
  custom networking.
