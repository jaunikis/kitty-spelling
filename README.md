# Kitty Spelling 🐱

A friendly Mac app for kids (10–12) to practise English spelling, with a pet cat that earns treats and toys.

## How a lesson works
1. Type the words, one at a time (Enter after each). Misspelled words are refused, with suggestions. Press **Start**.
2. The Mac reads a word aloud. **Say it again** repeats it. The typing box is always active.
3. Type the word and press Enter.
   - Right: a happy sound, the word shown big and green. It won't be asked again.
   - Wrong: a different sound and the correct spelling. The word comes back at the end until it is spelled right.
4. Review words are quietly added at the end: one tricky word (spelled wrong before) and the rest random earlier words.

Every word ever used, and the total number of words spelled right, are saved in
`~/Library/Application Support/KittySpelling/progress.json`. The star jar fills by one
for each correct word; every 50 a full jar goes on the shelf.

## The cat
Every correct word drops a reward into the cat's room: a treat (eaten), a toy, or
furniture (cat house, scratch post, scratch pad, cushion, cat tree, box, cat grass).
The cat runs over and eats, swats, chases, scratches or naps on it for 2–4 seconds.
Toys and furniture stay in the room until the star jar is full: then the cat levels up,
the room is cleared for a fresh start and the cat gets a new coat colour (10 coats). Between rewards the cat wanders,
grooms, naps and plays with its toys. Everything is drawn in code (SwiftUI Canvas).

## Settings (⌘,)
- **Voice:** pick any installed English voice and the speaking speed.
- **Sounds & Cat:** sound effects on/off, the cat's meow on/off, how many review words (0–5).
- **Words:** every saved word with how often it was asked, right and missed; remove words.

## Build and run
Runs on Mac (macOS 14+), iPad and iPhone (iOS 17+). Needs Xcode 16 or newer.

1. `git clone https://github.com/jaunikis/kitty-spelling.git`
2. Open `KittySpelling.xcodeproj` in Xcode.
3. Pick where to run it in the bar at the top of Xcode: **My Mac**, an iPad/iPhone simulator,
   or a real iPad/iPhone plugged in with a cable.
4. Press **⌘R**.

For a real iPad/iPhone the first time: in Xcode select the project ▸ target *KittySpelling* ▸
**Signing & Capabilities** ▸ Team ▸ add your Apple ID. On the device, allow the developer in
Settings ▸ General ▸ VPN & Device Management, and turn on Developer Mode if asked.
With a free Apple ID the app has to be re-installed from Xcode every 7 days.

Each device keeps its own words and cat. To move progress, use **Settings ▸ Backup**.

## App Store
Store texts, privacy label answers and checklist: [`AppStore/listing.md`](AppStore/listing.md).
Privacy policy: [`PRIVACY.md`](PRIVACY.md).
Screenshots: run with launch arguments `-demoData -demoScreen entry|quiz|done` for sample content.

## Roadmap
- [x] Step 1: spelling game, speech, sounds, word history, total progress jar
- [x] Step 2: animated cat, treats, toys, houses, scratch pads
- [x] Step 3: app icon, settings
- [ ] Later: moving to another Mac
