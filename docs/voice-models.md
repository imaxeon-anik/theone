# Voice typing

theOne can type what you say, on the phone and offline. It is optional: the keyboard works
the same without it.

## Getting it

1. Install the `theone-keyboard-voice` package (about 40 MB: the speech engine, no model).
2. **Settings → System → theOne keyboard → Languages**: tap **Download** under a language.
   Only that language's model is downloaded.
3. The mic key appears for that language: on the right of the strip below the keys, or in
   the compact layout between the emoji key and the space bar.

Tap the mic and speak. Each phrase is typed when you pause. Dictation stops when you tap the
mic again, touch any other key, hide the keyboard, or stay quiet for 3 seconds (5 seconds
before the first word). There is no mic key in password fields.

## Models

| Language | Model | Download | On the phone | Licence |
|---|---|---|---|---|
| English | Moonshine Tiny (English), quantized | 28 MB | 42 MB | MIT |
| Other languages | not available yet | | | |

- **Moonshine** by Moonshine AI: https://github.com/moonshine-ai/moonshine (MIT).
- The files are the ones converted for sherpa-onnx (`sherpa-onnx-moonshine-tiny-en-quantized-2026-02-27`,
  https://github.com/k2-fsa/sherpa-onnx/releases/tag/asr-models), unchanged. theOne repackages
  them with their LICENSE and a SOURCE note, as assets of the `voice-models` release of this
  repository, and checks each download against a checksum kept in theOne.
- **sherpa-onnx** (the speech engine in the package, with ONNX Runtime) by k2-fsa:
  https://github.com/k2-fsa/sherpa-onnx (Apache 2.0).

## Privacy

- Speech is turned into text on the phone. Nothing is sent anywhere.
- Audio is never saved: it is kept in memory only until its phrase is typed.
- The network is used only to download a model, when you tap **Download**.
- The microphone is on only while dictating.

## Storage

Models are kept in `~/.local/share/theone-keyboard/voice/<language>/`. **Delete** in Settings
removes one; removing the `theone-keyboard-voice` package does not delete them.

## Known limits

- English only for now. Spanish and Ukrainian models exist and may follow; other languages
  need a different model.
- Names and rare words are often misheard ("Anik" came out as "Arnica").
- Numbers come out as digits ("7:30", "3pm").
- Peak memory while dictating is about 170 MB; the service quits a minute after its last use,
  which frees it.
