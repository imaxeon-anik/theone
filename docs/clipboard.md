# Clipboard

How theOne's Paste chip and clipboard history work, in every kind of field, and what they
do with passwords.

## What theOne can see

Sailfish keeps one clipboard item, and only the app in front can read it. The keyboard
counts as in front only while it is open. So:

- Copies made while the keyboard is open are all seen.
- Of copies made while it is closed (in a password manager or the Browser, say), only the
  last one is seen, when the keyboard next opens. Earlier ones are overwritten before
  theOne can see them.

Sailfish has no clipboard history of its own, and no way for a keyboard to see every copy,
so this is as much as a keyboard can do.

## The Paste chip

The chip shows on the left of the suggestion bar (on the right of the Custom keys row, and
above the number pad) whenever there is something to paste and no word is being typed.

| Gesture | What it does |
|---|---|
| Tap | Paste the latest copy. |
| Swipe sideways | Paste & delete: paste the latest copy, then delete it from the clipboard and the history. With the history on, the next copy becomes the clipboard; with it off, the clipboard is empty. |
| Hold | A menu (below). Slide to a row and let go; letting go off the menu does nothing. |
| Slide down off the bar, then let go | Nothing. |

The menu that holding opens:

| | History on | History off |
|---|---|---|
| Ordinary field | The recent copies, newest first, then **Clear clipboard** (empties the history and the clipboard) | **Delete latest copy** |
| Password field | **Delete latest copy** | **Delete latest copy** |

Delete latest copy deletes only the current copy, from the clipboard and the history. The
rest of the history stays, and with the history on, the next copy becomes the clipboard.

The chip shows the start of the copy as a preview, except in password fields.

## Clipboard history

Settings → System → theOne keyboard → Clipboard → **Clipboard history**: a slider from Off
(the default) to 5 copies.

- Kept in memory only: never written to disk, dconf or the learned-words database, and gone
  when the keyboard restarts or the phone reboots.
- Lowering the slider drops the oldest copies; Off empties the history.
- Empty clipboards are skipped.
- A copy already in the history moves to the top instead of appearing twice.
- Selecting text copies as the selection grows ("hello", then "hello there"). A copy that
  grows or shrinks within 3 seconds counts as one copy.
- If another app empties the clipboard (a password manager clearing it after a few
  seconds), the copy that was on it leaves the history too. It counts once the clipboard
  has stayed empty for a second; opening the keyboard empties it only for a moment.
- If the clipboard is empty but the history is not, the chip offers the newest copy in the
  history (not in password fields).

## Password fields

- The chip shows no preview: it reads **Swipe: paste & delete**.
- Holding the chip shows only **Delete latest copy**, never the other copies.
- Copies made while in a password field are not kept in the history.
- Tap and swipe work as anywhere else.

## Passwords

theOne cannot tell that a copy is a password. Password managers put plain text on the
clipboard, and Sailfish has no "this is a password" flag (KDE has one for its clipboard
history). So until you use it, a copied password is like any other copy: the chip shows
its start in ordinary fields, and with the history on it is kept.

- **Swipe the chip** when you paste a password: it is pasted, then deleted from the
  clipboard and the history, so it is left nowhere.
- If your password manager clears the clipboard and the password is still the latest copy,
  it leaves the history too.
- If you copy something else before your password manager clears the clipboard, the
  password stays in the history. Password managers differ in how they clear (some only if
  their copy is still there, some whatever is there), so theOne cannot follow that case.
  Clear clipboard, or a keyboard restart, removes it.

## Other fields

URL and e-mail fields, the number pad and the Custom keys row all have the same chip, with
the same gestures, menu and history.
