# Proper Bank

A World of Warcraft: Forever addon that sorts the character bank into named bags. The bags are categories on top of the real bank. They do not add slots.

Interface 16001. The addon folder must be named `ProperBank`.

## Install

Copy the `ProperBank` folder into:

`World of Warcraft/_forever_/Interface/AddOns/ProperBank`

The folder name has to match the addon name. Enable **Proper Bank** on the addon list. The first time you add it, restart the client. After that, `/reload` is enough for Lua changes.

## Open the bank

Talk to a banker. Proper Bank opens in place of the default bank window. Closing it closes the bank.

`/pb` or `/properbank` toggles the window while the banker is open. There is also a keybind, **Proper Bank**, under AddOns.

## Custom bags

The list on the right is your categories.

- **All** shows every bag, one section after another. **Show all items in one bag** in settings turns that page into a single pile.
- Named bags are yours. **+ New bag** adds one.
- **Unsorted** holds anything that is not filed. It also shows how many real bank slots are still empty.

Drag an item onto a bag tab to file every copy of that item. Dropping it on an empty slot in that bag does the same. Right-click an item to pick a bag. **This item only** files that one piece and leaves the other copies where they are.

Alt-click an item, or use **Withdraw**, to send it back to your bags.

Right-click a bag tab to rename it, change its icon, or delete it. The carets on the right of a name move that bag up or down. The number on the icon is how many items are filed there.

**Open** and **Collapse** fold every section on the All page.

## Real bank bags

The pane under the window is the character’s bank bag bar: the bags you have equipped, empty slots, the price of the next slot, and **Purchase**. The gold on the right is the gold you are carrying.

## Commands

| Command | What it does |
| --- | --- |
| `/pb` | Open or close Proper Bank. A banker has to be open. |
| `/pb help` | Print the short command list. |
| `/pb settings` | Open settings. |
| `/pb default` | Show or hide the normal bank window. |
| `/pb scale 1` | Set the window scale, from 0.7 to 1.5. |
| `/pb sets` | Make a bag for each equipment set and file those items. |
| `/pb equipped` | File what you are wearing into a new bag. |

## Settings

**Window** covers scale, columns, rows, item icon size, the portrait, the header, the search box, and whether the default bank stays hidden.

**Background** picks the pane texture. Bank is the standard one. Tile size 0 turns tiling off. The color tints the texture.

**Bag tabs** covers icon size, spacing, item counts, the single-pile All page, Unsorted on top, and the bag name color.

**Profiles** share those display settings across characters. The bags themselves stay on the character that made them.

## Saved data

`ProperBankDB` is account-wide and holds profiles. `ProperBankCharDB` is per character and holds the bags and which items are filed in them.
