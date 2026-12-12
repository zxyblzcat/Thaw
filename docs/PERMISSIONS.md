# Permissions

## What Thaw asks for

| Permission | Do you need it? | What Thaw does with it |
|---|---|---|
| Accessibility | Yes | Moves menu bar items. Without it, nothing can be hidden. |
| Menu Bar Layout Access | Only with Thaw 3 on macOS 27 | Reads the one file where macOS 27 keeps the menu bar's order. |

Thaw asks for the permission it needs the first time it opens.

## Grant or check a permission

1. Right-click Thaw's icon in the menu bar and choose **Settings…**.
2. In Thaw 2, choose **Advanced**, then **Permissions**. In Thaw 3, choose **Privacy**.
3. Grant the one that is missing.

## Accessibility

Thaw needs it to move items between sections. Hiding, revealing and rearranging all depend on it.

To reset it and be asked again, run this in Terminal:

```sh
tccutil reset Accessibility com.stonerl.Thaw
```

Then open Thaw and grant it when the prompt appears.

## Menu Bar Layout Access

This is for Thaw 3 on macOS 27. Thaw 2 does not ask for it.

macOS 27 keeps the menu bar's order in one protected file. Thaw shows a panel, you pick that file, and Thaw can read that file and no other. With it, items move into place without your pointer moving.

If you decline, Thaw offers Full Disk Access as a fallback. It never asks for that first.

## Apps that control Thaw

An app that changes Thaw's settings through `thaw://` links has to be authorized first. The first time, Thaw shows a dialog with the app's name and what it wants. See [URL schemes](URI_SCHEMES.md).

If items still do not move after Accessibility is granted, see [Frequent issues](../FREQUENT_ISSUES.md).
