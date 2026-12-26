# 3MCal

A macOS desktop widget that shows three months side by side.

![3MCal widget](docs/preview.png)

- Two sizes: **3MCal** (as wide as two small widgets) and **3MCal Large**
- Previous, current and next month, or the current month and the next two
- Week starts on Monday, Sunday, or the system setting
- Click a month in the widget to open it in a full calendar with month and year views; swipe with two fingers to move
- Follows the system language (English and Turkish), Light and Dark mode
- No tracking and no network access

## Install

Paste this into Terminal:

```bash
git clone https://github.com/mu5tafacool/3MCal.git && ./3MCal/scripts/install.sh
```

It builds the app and its widget in about a minute and puts them in `/Applications`, replacing an older copy. Then right-click the desktop, choose **Edit Widgets** and search for **3MCal**.

You need macOS 14 or later. You do **not** need Xcode, only Apple's free Command Line Tools. If they are missing, macOS offers to install them. Accept, wait until it is done, and paste the command again.

To remove it, run `scripts/uninstall.sh`.

### Widget options need a free Apple certificate

The widget works without an Apple account. But macOS passes the **Edit Widget** choices only to widgets signed with a Team ID, so without one the widget keeps its default settings.

A free Apple ID is enough, but this step needs Xcode: there, open **Settings > Accounts**, add your Apple ID, then choose **Manage Certificates > + > Apple Development**. Run `scripts/install.sh` again and it uses the certificate.

An app signed this way contains your Apple ID email, so do not share that build.

## Code

| Folder | Contents |
|---|---|
| `Shared` | Date math, models and the calendar view |
| `Widget` | The widget and its options |
| `App` | The small host app |
| `Tests` | Tests for the date math |
| `Prebuilt` | The widget options, described by Xcode so that others do not need it |

`project.yml` defines the Xcode project. Run `xcodegen generate` to create it.

To run the tests, use `scripts/test.sh`. It needs Xcode and [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`). Run it after changing the widget options too, because it also refreshes `Prebuilt`.

Apple Calendar events are planned next. The view can already draw them; see `Shared/Services/EventKitPlaceholder.swift`.

## License

[MIT](LICENSE)
