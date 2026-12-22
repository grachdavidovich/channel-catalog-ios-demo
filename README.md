# Telegram Channel Catalog

A second way to browse a Telegram channel. Readers can switch between the feed and a catalog of posts organized by the channel's admins.

https://github.com/user-attachments/assets/faf4c15b-608b-44be-9131-e79131b0bd81

[Download the original MP4 (1440 × 1440, 41 MB)](Preview/ChannelCatalog.mp4?raw=true) · [Run the iPhone demo](#run-the-iphone-demo) · [Telegram iOS patch](Integration/) · [@grach_bay](https://t.me/grach_bay)

<table>
  <thead>
    <tr>
      <th width="25%">Feed</th>
      <th width="25%">Catalog</th>
      <th width="25%">Chats</th>
      <th width="25%">Editor</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td width="25%" align="center"><a href="Preview/Feed.png"><img width="220" src="Preview/Feed.png" alt="Channel feed showing the original post"></a></td>
      <td width="25%" align="center"><a href="Preview/Catalog.png"><img width="220" src="Preview/Catalog.png" alt="Catalog with a featured post, sections and recent posts"></a></td>
      <td width="25%" align="center"><a href="Preview/Chats.png"><img width="220" src="Preview/Chats.png" alt="Posts in the Chats section in a two-column grid"></a></td>
      <td width="25%" align="center"><a href="Preview/Editor.png"><img width="220" src="Preview/Editor.png" alt="Admin editor with draggable blocks and a publish button"></a></td>
    </tr>
  </tbody>
</table>

*Screenshots from the iPhone simulator. The video is a FilmCraft presentation of the interactions.*

## Try it on Telegram Designers

Imagine you saw an idea for chat replies weeks ago but forgot the author's name. Open **Catalog**, choose **Chats**, and browse the thumbnails. Tap a card to read it, then use **Open in feed** to see the original post in context. Each section remembers whether you prefer a grid or a list.

An admin can feature posts in the carousel, group existing posts into sections, edit titles and covers, and drag blocks into a new order. **Recent** picks up the latest 10 posts by default, including posts outside any section. The admin can change that number.

## Run the iPhone demo

The standalone app uses Swift and UIKit. It comes with 48 sample posts from [Telegram Designers](https://t.me/designers). You can explore both roles offline without a Telegram account, API keys or a server.

1. On a Mac with Xcode and an iOS Simulator runtime, open [ChannelCatalogDemo.xcodeproj](ChannelCatalogDemo.xcodeproj).
2. Select **ChannelCatalogDemo**, choose an iPhone simulator and press **⌘R**. The project targets iOS 15 or later. The reference setup uses Xcode 26.4 and an iPhone 17 Pro simulator.
3. Tap **Telegram Designers** in the top bar to switch roles. The app starts as an admin. The demo UI is in Russian.

| What to try | Where to tap |
| --- | --- |
| Browse as a subscriber | Choose **Подписчик**. Switch between **Лента** (Feed) and **Каталог** (Catalog). Open **Чаты** (Chats) and try the grid and list buttons. |
| Find the original | Open a card inside a section and tap **Открыть в ленте** (Open in feed). |
| Rearrange the catalog | Choose **Админ**, tap the pencil, then press and hold **Свежие** (Recent). Drag it above **Разделы** (Sections). Tap the eye to preview the draft. |
| Publish the change | Tap **Опубликовать каталог** (Publish catalog). The app switches to the subscriber view with the new block order. |
| Test a new post | Return to the editor, choose **Новый пост** (New post), and tap **Опубликовать в демо** (Publish in demo). Check the feed and Recent. |

**Publishing is local.** The app stores the draft and the published catalog separately on the device. New posts appear in the feed and Recent immediately. Changes to curated sections appear when the admin publishes the catalog. Nothing is sent to Telegram. Following links to original posts or GitHub opens external content.

## How it fits into Telegram

The [shared UIKit code](submodules/TelegramUI/Sources/) handles browsing, editing, previews and transitions. The [standalone app](Demo/) supplies local messages, storage and role switching. The [experimental patch](Integration/ChannelCatalog.patch) connects the same UI to Telegram iOS channel history, message navigation and admin permissions.

The full Telegram client with this patch has not been built or tested. Catalog publishing stays local in both versions. Sharing a catalog across accounts or devices would require a sync mechanism.

## Author and license

Created by [@grach_bay](https://t.me/grach_bay) · [GitHub](https://github.com/grachdavidovich)

This is an unofficial Telegram client concept.

Copyright © 2026 @grach_bay. The original source code and patch contributions are licensed under the [GNU General Public License, version 2 or any later version](LICENSE) (`GPL-2.0-or-later`). See [third-party notices](THIRD_PARTY_NOTICES.md) for Telegram code, artwork and sample media.
