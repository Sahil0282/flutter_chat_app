# Design

Natter is an **Operate** surface: people come to talk, not to look at the interface. Precision and restraint; personality lives in a warm palette, two typefaces and one motion moment.

## World

Warm paper and ink. Light theme is an off-white with a hint of warmth, dark theme is a warm near-black, never blue-grey. The user's own messages carry the accent; everything else stays neutral so the conversation is the brightest thing on screen. Theme follows the system by default (people chat at night and in daylight), and can be pinned in Settings.

## Colour

Neutrals (light / dark):

| Role | Light | Dark |
|---|---|---|
| Canvas | `#F7F4EF` | `#121110` |
| Surface | `#FFFFFF` | `#1B1A18` |
| Container (other bubble, inputs) | `#EFEAE3` | `#262421` |
| Outline | `#D9D2C7` | `#3A3733` |
| Ink | `#1C1B19` | `#EDE9E3` |
| Muted ink | `#67625A` | `#A59F95` |

Accents, chosen in Settings. Light uses white text on the accent, dark uses a lighter accent with dark text; every pair passes 4.5:1.

| Accent | Light | Dark |
|---|---|---|
| Persimmon (default) | `#C2410C` | `#FB8A5B` |
| Lagoon | `#0F766E` | `#5EEAD4` |
| Iris | `#5B45D6` | `#B4A7FF` |
| Moss | `#4D7C0F` | `#A3D65C` |

Avatars use a hue taken from the user id, at fixed lightness and saturation, so a person keeps the same colour everywhere.

## Type

- **Bricolage Grotesque** (600, 700): wordmark, page titles, empty-state headings. Tracking -0.02em on large sizes.
- **Figtree** (400, 500, 600, 700): everything else. Message text 15.5/1.4.
- Both are bundled in `assets/fonts` (OFL), never fetched at runtime.

## Shape and depth

Bubbles 20 px radius; the corner next to the sender's side tightens to 6 px on the last bubble of a group. Cards are avoided: lists are flat rows with dividers made of spacing. Elevation only on the composer when content scrolls under it.

## Motion

One authored moment: a new message enters from its side (own messages rise from the composer, incoming slide in from the left), 260 ms ease-out-cubic with a small scale from 0.96. The typing indicator breathes. Everything else is instant. Reduced motion turns entrances off.

## Layout

- Under 840 px: one pane, push navigation.
- 840 px and wider: chats list (360 px) beside the conversation, with a quiet placeholder when nothing is open.
- Message column max 720 px so long lines stay readable.

## Icons

Material Symbols, rounded style only. Emoji appear only as message content and reactions.
