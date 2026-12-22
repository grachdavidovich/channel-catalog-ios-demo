# Channel Catalog for Telegram iOS

[ChannelCatalog.patch](ChannelCatalog.patch) targets [Telegram iOS at `4334a025`](https://github.com/TelegramMessenger/Telegram-iOS/tree/4334a025cfdfcbf10ed5d98d5f07914797e7c19f). It includes the shared Swift files, Telegram adapters, chat controller changes, and the Fluent Emoji artwork and notice.

**Status** · Experimental source integration. The standalone app has run in iPhone Simulator. The patched Telegram client has not been built or tested. To try the interaction without an account, [run the standalone project](../README.md#run-the-iphone-demo).

## Apply the patch

Start in the root of this catalog repository. These commands create a separate Telegram checkout alongside it. Use a fresh directory so the patch stays separate from any other client changes.

```sh
patch_file="$PWD/Integration/ChannelCatalog.patch"
git clone https://github.com/TelegramMessenger/Telegram-iOS.git ../Telegram-iOS-Catalog-Host
cd ../Telegram-iOS-Catalog-Host
git switch --detach 4334a025cfdfcbf10ed5d98d5f07914797e7c19f
git submodule update --init --recursive
git apply --check "$patch_file" && git apply "$patch_file"
```

Follow the [upstream build guide at that revision](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/README.md) for the full client's Xcode version, API credentials and build configuration. The patch contains all the files it needs from this repository. Leave the standalone `Demo/` sources out of the Telegram build.

## Where the feature appears

Open [@designers](https://t.me/designers) to see the sample layout against channel history. Readers can browse without gaining admin permissions. In other broadcast channels, the entry point is limited to the creator or an admin with permission to change channel information.

The catalog stays out of restricted or copy-protected channels. The editor checks the current participant's permissions before saving. Posting requires permission to publish channel messages as well.

## What publishing does

| Action | Standalone demo | Patched client |
| --- | --- | --- |
| Publish catalog | Saves the local layout and switches roles | Writes a local catalog for the current account and channel |
| Publish a post | Adds a local example | Can send a real message after explicit confirmation |
| Open in feed | Scrolls to the local sample | Navigates to the channel message by ID |

**Use care when testing the composer.** Confirming a post in a signed-in client can send or schedule a message to the selected channel. Publishing the catalog itself creates no channel message, attachment or pin. Other users will not receive layout updates.

## Source map

- `ChatController.swift` and `ChatControllerNode.swift` add the view switch, coordinate feed visibility and open the original message.
- `ChannelCatalogTelegram.swift` reads channel history, loads thumbnails, checks admin rights and stores a separate layout per account and channel.
- `ChannelCatalogDelivery.swift` handles confirmed sends, scheduling and delivery tracking.
- [Shared sources](../submodules/TelegramUI/Sources/) implement the reader, editor, archive picker, post composer and animations. The patch includes a snapshot of these files.

Catalog changes by [@grach_bay](https://t.me/grach_bay), 22 December 2026. Source code is available under [GPL v2 or later](../LICENSE). [Third-party notices](../THIRD_PARTY_NOTICES.md) cover the included artwork and upstream project.
