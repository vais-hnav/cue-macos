# Cue

Cue turns documents into reminders on your Mac. For example, tell Cue to remind you to arrange a ride when it sees a boarding pass. Cue checks files and pasted text on your device. It can also watch a folder for new documents.

![Cue matches a sample boarding pass to an airport reminder](docs/demo.gif)

## Try a sample

You’ll need macOS 26, Apple Intelligence with its on-device model downloaded, and Xcode 26 or its command line tools. Run these commands from the project folder.

```sh
./build.sh
open Cue.app
```

Choose **Try sample** to see a fictional flight and the text that triggered the reminder. Snooze it, then use **Inbox → Snoozed → Return now** to bring it back.

Cue saves matching excerpts and file paths locally. [Read about privacy, supported files and limits](cue-macos.md).
