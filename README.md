# Kitty Spelling 🐱

A friendly Mac app for kids (10–12) to practise English spelling, with a pet cat that earns treats and toys.

## How a lesson works
1. Type the words, one at a time (Enter after each). Misspelled words are refused, with suggestions. Press **Start**.
2. The Mac reads a word aloud. **Say it again** repeats it. The typing box is always active.
3. Type the word and press Enter.
   - Right: a happy sound, the word shown big and green. It won't be asked again.
   - Wrong: a different sound and the correct spelling. The word comes back at the end until it is spelled right.
4. Two words from earlier lessons are quietly added at the end for review.

Every word ever used, and the total number of words spelled right, are saved in
`~/Library/Application Support/KittySpelling/progress.json`. The star jar fills by one
for each correct word; every 50 a full jar goes on the shelf.

## Build and run
Needs macOS 14 or newer and Xcode 16 or newer.

1. `git clone https://github.com/jaunikis/kitty-spelling.git`
2. Open `KittySpelling.xcodeproj` in Xcode.
3. Press **⌘R**.

## Roadmap
- [x] Step 1: spelling game, speech, sounds, word history, total progress jar
- [ ] Step 2: animated cat, treats, toys, houses, scratch pads
- [ ] Step 3: app icon, settings, moving to another Mac
