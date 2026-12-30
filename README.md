<img src="docs/PagePls.png" alt="PagePls" width="112">

# PagePls

Page through the built-in Looking For Group browser in WoW Forever. Scroll down for the next page, up for the previous one, or use the gold arrows between the message and invite buttons.

Left-click the blue book on the minimap to toggle paging per character. The book turns gray when paging is off. Use `/pagepls off` to restore normal scrolling.

## Install

1. Download **PagePls.zip** from [GitHub Releases](https://github.com/LucasKarlsten/PagePls/releases).
2. Extract into the Forever client's `Interface/AddOns` folder. Check for `Interface/AddOns/PagePls/PagePls.toc`.
3. Restart the game and enable PagePls. Open Looking For Group and browse a busy dungeon.

## What changes

PagePls uses Blizzard's existing results and buttons. It measures expanded rows and section headings, fitting only whole entries on each page. The last page can have empty space below it. A category heading stays with its first child whenever possible. A section spanning multiple pages has its original heading only on the first of those pages.

Changing the activity or category starts at page one. Refreshing the same search keeps the current page number when possible. A shorter list clamps to its last page. One-page lists use the standard browser. The addon does not request additional results from the server.

| Command | Action |
| --- | --- |
| `/pagepls` | Show status and current page |
| `/pagepls next` or `/pagepls prev` | Move one page |
| `/pagepls off` | Restore normal scrolling for this character |
| `/pagepls on` | Enable paging again |
| `/pagepls debug` | Print row count, visible height, offset and paging state while browsing |

## In-game checks

- Find a long list with Groups and Players. Turn through every page and back, checking the first and last names at each boundary.
- Collapse and expand a section. Refresh and switch dungeons. Check the selection, whisper and invite controls on a later page.
- Try a short list and an empty search. Verify that turning the addon off restores the scrollbar and normal scrolling.
- If the UI behaves unexpectedly, include the output of `/pagepls debug`, a screenshot and the client version in a [bug report](https://github.com/LucasKarlsten/PagePls/issues).

Run `lua5.1 tests/pages.lua` from the repository root. Tests include 5,700 pagination cases and a mock of the native ScrollBox. The integration targets [Forever's vanilla-style browser](https://github.com/reckhou/WoWBlzCode/tree/HEAD/Forever/BlizzardInterfaceCode/Interface/AddOns/Blizzard_GroupFinder_VanillaStyle) and does not support replacement LFG windows.

Also in the Pls collection: [PotPls](https://github.com/LucasKarlsten/PotPls).
