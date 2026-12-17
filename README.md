<h1 align="center"><img src="docs/icon.png" width="128" alt="Pairs icon"><br>Pairs</h1>

<p align="center">A tiny macOS app that auto-closes quotes and brackets,<br>everywhere you type, systemwide.</p>


<p align="center"><a href="https://github.com/aminozuur/pairs/releases/latest/download/Pairs.dmg"><img src="docs/download.svg" width="260" alt="Download for Mac"></a></p>
<p align="center"><sub>Free · macOS 15 or later · Apple Silicon</sub></p>

Type `(` and Pairs adds the `)` for you, with the cursor in between. It does the same for `[ ]`, `{ }` and quotes, in every app on your Mac, wherever you type.



https://github.com/user-attachments/assets/e69ad55b-2e9a-4223-a2e3-84f082c88bd6



<p align="center"><img src="docs/settings.png" width="460" alt="Pairs settings"></p>

## What it does

- **Closes what you open:** `(`, `[`, `{` and `"` get their partner, with the cursor placed in the middle.
- **Steps over closers:** typing `)` right before an auto-added `)` just moves past it, so you never end up with two.
- **Wraps selected text:** select a word and press `(` or `"` to get `(word)` or `“word”`. Bold, links and colors stay. Changed your mind? Cmd+Z removes the pair and selects the text again. You can turn wrapping off in Settings.
- **Deletes in pairs:** Backspace right after an opener removes both halves.
- **Typographic quotes:** pick curly “ ”, straight " ", German „ “ or French « ».
- **Stays out of your way:** it's off in code editors, which close brackets themselves, and in terminals, where keys are often commands, and you can turn it off in any app from the menu bar.

## Install

1. [Download **Pairs.dmg**](https://github.com/aminozuur/pairs/releases/latest/download/Pairs.dmg), open it and drag Pairs onto Applications.
2. Open **Pairs** from your Applications folder.
3. Pairs opens its settings. Click the salmon **ACCESSIBILITY** box and switch Pairs on in the list that opens. You only do this once.

Pairs is signed and notarized by Apple.

Requires macOS 15 or later on an Apple Silicon Mac.

## Privacy

Pairs works entirely on your Mac. It only goes online to check for updates, which you can turn off. It stores nothing, and the code is open source.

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
