# Cue

A Mac reminder app that reads a document and matches it to an event you choose. A boarding pass can remind you to arrange a ride. A lunch receipt can remind you to file an expense.

![Cue matches a sample boarding pass to an airport reminder](docs/demo.gif)

## Build and try it

Use macOS 26 with Apple Intelligence enabled, the on-device model downloaded and Xcode 26 or its command line tools. The app builds from source with no third-party packages.

```sh
git clone https://github.com/vais-hnav/cue-macos.git
cd cue-macos
./build.sh
open Cue.app
```

1. Choose **Try sample**. Inspect the event, reminder and source excerpt for a fictional flight.
2. Snooze it for one hour, then choose **Inbox → Snoozed → Return now**. Press **⌘F** to search recent checks.
3. Choose **New cue**. Enter “A hotel reservation is confirmed” and “Ask for a quiet room”. Paste a confirmation to test your rule. Or choose the receipt image in **Examples** to try OCR.
4. To automate checks, select a dedicated **Watch folder**. Cue records the existing files, then checks new or changed files once their metadata settles. Hidden files, symlinks and subfolders are skipped.

Closing the window keeps Cue running. Quit with **⌘Q**. Overdue snoozes return on wake or next launch. Optional private notifications cover folder matches and returning reminders.

## How matching works

```mermaid
flowchart LR
  A[File or folder change] --> B[PDFKit and Vision]
  B --> C[Document text]
  P[Pasted text] --> C
  C --> D[Summarize event]
  D --> E[Constrained classification]
  F[Active cues] --> E
  E --> G[Local library]
  G --> H[Inbox and Activity]
```

Two Apple Foundation Models sessions summarize the event and choose one active category or Other. Cue uses the reminder you wrote. A match never sends a message, modifies the source or books anything.

## Privacy and limits

- Text extraction and matching run locally. macOS may download files from a synced folder. The app is ad hoc signed for local use.
- Cue stores rules, filenames, watched file metadata, dates and up to 650 characters plus the path for matches in `~/Library/Application Support/Cue/library.json`. This file is plain JSON. **Clear history** keeps open and snoozed reminders. **Stop watching** clears the index.
- Up to 12 English cues and one match per document. PNG, JPEG, HEIC, TIFF, WebP, PDF, UTF-8 TXT and Markdown up to 24 MB. Cue checks the first 4,500 characters from up to five pages. OCR and classification can miss important events. Verify the source.

## Tests

```sh
bash Tests/check.sh
bash Tests/ui.sh
.build/CueTest.app/Contents/MacOS/Cue --ui-test .build --reminders
.build/CueTest.app/Contents/MacOS/Cue --ui-test .build
```

The first command tests storage and reminder logic without model access. The UI tests use a temporary library and require a graphical session. The last test also exercises on-device inference and folder monitoring.
