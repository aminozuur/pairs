<p align="center"><img src="docs/icon.png" width="128" alt="Pairs icon"></p>

<h1 align="center">Pairs</h1>

<p align="center">Auto-close quotes and brackets, everywhere you type, systemwide.</p>

Type `(` and Pairs adds the `)` for you, with the cursor in between. It does the same for `[ ]`, `{ }` and quotes, in every app on your Mac, wherever you type.



<p align="center"><video src="https://github.com/user-attachments/assets/e69ad55b-2e9a-4223-a2e3-84f082c88bd6" width="520" controls></video></p>



<p align="center"><img src="docs/settings.png" width="460" alt="Pairs settings"></p>

## What it does

- **Closes what you open:** `(`, `[`, `{` and `"` get their partner, with the cursor placed in the middle.
- **Steps over closers:** typing `)` right before an auto-added `)` just moves past it, so you never end up with two.
- **Deletes in pairs:** Backspace right after an opener removes both halves.
- **Typographic quotes:** pick curly “ ”, straight " ", German „ “ or French « ».
- **Stays out of your way:** it's off in code editors, which close brackets themselves, and in terminals, where keys are often commands, and you can turn it off in any app from the menu bar.

## Install

1. Download **Pairs.dmg** from the [latest release](../../releases/latest), open it and drag Pairs onto Applications.
2. Open **Pairs** from your Applications folder.
3. macOS will say it can't check the app, because Pairs isn't notarized by Apple. Open **System Settings → Privacy & Security**, scroll down and click **Open Anyway**. You only do this once.
4. Click **Allow Keyboard Access** in the welcome window and switch Pairs on in the Accessibility list.

Requires macOS 15 or later on an Apple Silicon Mac.

## Privacy

Pairs needs Accessibility access to see which key you just pressed. It only looks at that one key, keeps nothing, and never connects to the internet.

## Uninstall

Quit Pairs from its menu bar icon, delete it from Applications, and remove it from **System Settings → Privacy & Security → Accessibility**.

## Build from source

You need Apple's Command Line Tools (`xcode-select --install`), not the full Xcode.

```sh
./build.sh        # run the tests, build Pairs.app, install it in ~/Applications
./build.sh test   # only run the tests
```

## License

[MIT](LICENSE)
