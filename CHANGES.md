# Warmo

Warmo is a modified version of **Wuber 3.0.3** by Anita Lift (https://github.com/WuberAddon/wuber), changed in December 2026.
Both are under the GNU General Public License, version 3 only (see `LICENSE`). Warmo is not made or endorsed by Wuber's author.
It speaks Wuber's network, so everybody on it can see and book each other. Run only one of them.

## 1.0.4 (31 December 2026)
- The boxes a fare is typed in are wider, so two digits of silver fit (`Canvas:Coins`, Kit/Look.lua).

## 1.0.3 (31 December 2026)
- Back, off by default: summons on the world map and on the flight master's map (`Kit/Map.lua`, after Wuber's `UI/Map` and
  `UI/FlightPins.lua`). One small portal a place, for whoever the Ride tab lists. Pointing at the
  game's own icon there shows the same card under its tooltip, which itself is left alone. No price tags, rings, route line, dimming or "Ride here".
- With that on, an open world map makes the engine look for drivers again (`W.Map.OpenFor`, Net/Discovery.lua), within Wuber's own limits.
- A click on the orb at the end of a ride leaves the orb up, also when the window was closed during the ride (Kit/Ride.lua).
- Fares, and what a rider offers when asking, are typed in two boxes, gold and silver (`Canvas:Coins`, Kit/Look.lua), in place of - and +.
- In a fight the orb is dimmed, no longer nearly black. A window opened in the fight shows a picture of the orb where the game refuses to show the
  button itself (`StandIn`, Drive/Button.lua).
- Stuck on "Only riders on Wyft can see you": names that refuse stay in the game's channel list until a logout, and Warmo stopped trying
  further ones too early. Wyft's channel now waits up to 45 s for ours, so it doesn't take the place ours needed (Net/Wyft.lua); up to four
  refused names go uncounted while 2 places of the game's limit stay free, not 3 (`LOOSE_FREE`, Net/ChannelSlots.lua); when shut out, the
  refused names are saved, so the next login starts past them (`keepShut`, Net/Channels.lua); and the box says to log out and back in.

## 1.0.2 (31 December 2026)
- A driver's row has a line under the name only if they wrote a note or give a gift. It used to fill in the character's name; that is
  in the row's tooltip now. A note that is only the driver's own name isn't shown either.
- The window's top bar has Shrink (two overlapping squares) and Close in place of Settings and Shrink. The minimap button's right-click
  opens a small menu (Ride, Drive, Settings) instead of the settings.
- While you drive, your own row stands in the Ride list. It is read from your own beacon as it came back on the channel (`W.OwnRow`,
  Net/Beacons.lua), not from your settings. Nothing more is sent for it.
- Drivers alike in fare and wait go by the engine's own shuffle per rider (`W.TieRank`) on Ride and in the alerts, not by name.
- The shrunk orb is as large as it last was in the window, times the "Orb size when shrunk" setting (it was always 112 times that).

## 1.0.1 (31 December 2026)
- New: `Net/Wyft.lua`, after Wyft 1.0.10's `Net/Listen.lua` (https://github.com/tidewarden/Wyft, GPL-3.0). Warmo also joins Wyft's own
  channels (WyftRide, WyftLift...), one at a time, hears the drivers there and says there what it says on Wuber's. Prefix, protocol and
  Wuber's channels are unchanged. What goes out there counts in the same limit per minute, with two places kept for Wuber's.
- If Wuber's channels let you in nowhere, Wyft's carries on alone, and the Drive tab says that only riders on Wyft see you.
- A place that a Wyft driver names by whisper is read as a place in Wyft's list, not in Wuber's.
- Back: the picture a driver picks (Wuber's "badge", field 12) and the medal for their rank (field 22), in the driver lists and under
  Settings > How you appear. The six pictures are drawn new, by `art/art.py`; the rank medals are Wuber's own.
- The gift no longer takes the place of the driver's note. It has a field of its own at the end of the beacon (36, the item's id), which
  only Warmo reads. The note (field 23) says it behind the driver's own words as far as 32 letters go, for riders on Wuber and Wyft.
- Boxes of several lines (Settings > Messages) stand in a frame of a fixed size, since the game resizes them at every letter.
- Ride: a zone's or place's heading folds its list away instead of opening a page. Remembered, apart for Open now and All places.
- Says 4.2.0 on the network (`W.VERSION`), Wuber's last release, instead of 3.0.3. The code of the two is the same; it stops Wuber 4.2.0 calling
  a Warmo in its crew the older one.

## 1.0.0 (31 December 2026)
- The first public release. The same code as 0.2.7.

## 0.2.7 (31 December 2026)
- The orb turns green when your click has reached the portal, until the summon is out or you move.

## 0.2.6 (31 December 2026)
- Removed: GLOW UP, the streak of tipped rides (LIT, GLOWING, BLAZING, SUPERNOVA), with its chat lines, medals and saved data.
  Drivers on Warmo are announced with it switched off (field 30 is always "0"), so riders on Wuber see none either.
- Removed: the count of days in a row, for riding and for driving.
- Removed: BALLER MODE, the 5g tip with the gold shades. Warmo neither sends nor shows it. A rider on Wuber who tips that way is a
  normal tip here. A guildie's free ride now ends when they land, without the 90 seconds it waited for that tip.
- Removed: all medals (milestones), with what they had saved. Driver ranks (Cabbie, Black Cab...) and rider levels stay.

## 0.2.5 (31 December 2026)
- New: `Drive/Portal.lua`. While there is a portal for you to click, clicking the orb or pressing its key clicks the portal.
  You have to face it. It can be turned off under Settings > Crew.

## 0.2.4 (31 December 2026)
- Back: alerts on a second account, notes on riders, star ratings, Wuber Hour, a switch per place when the crew covers several,
  and marking crew members as your own characters (they share notes, blocked riders and the requests they hear).
- "Guildies ride free" moved to Places and gifts, and riders see "free" on those drivers in the list.
- Wuber Hour keeps its name, since it belongs to the whole network.
- New: `Net/Members.lua`. A rider who finds no driver for 20 seconds looks at who is in the network's hidden channel and asks
  a few of them by whisper, picked at random. It takes the place of a built-in list of drivers. The sending limits are unchanged.
- The portal is painted like the kits' art, and the ends of its arms go over the ring. New icon to match. The small icon (minimap, settings, addon list) is drawn separately, by `art/small_icon.py` (1.0.1).
- Under the shrunk orb the line no longer runs out of room.
- Ride lists places under their zone. Searching a zone lists every driver in it with the place they summon to. "Tell me" on a
  zone goes off for any place in it; "Ask" on a zone goes out as its main town, since the network takes no whole zones.

## 0.2.3 (31 December 2026)
- The game's own sounds in place of Wuber's sound files.

## 0.2.2 (31 December 2026)
- Click a rider for more: next up, paid, free ride, not a rider, wrong invite, get the addon, block. Riders who left owing are listed.
- A driver who says no comes with the next best one to book. Paying: what to type stands under the trade window, with a warning when it is not your driver.
- Back: warlocks heard in chat, "Summon me" in a raid, running the rides for a warlock friend, the lowest price you take, the server type.
- Clickers are called when a portal opens. Stopping shows what the shift brought.

## 0.2.1 (31 December 2026)
- Back on Drive: whether riders can see you, how many are looking, and what they ask for.

## 0.2.0 (31 December 2026)
- A new window in place of the phone: Ride, Drive, Crew and Gold round one orb, and a settings window of its own.
  The orb is the big button. It invites, summons, whispers and opens the trade. It never accepts a trade: that click is yours.
- Every rider shows the step they are on, with one button that whispers them the right line.
- Each place keeps its own fare; the fares of other drivers near you are listed under Fare.
- Removed: the phone, themes, maps and pins, badges, ranks, seasonal effects, Wuber Eats, Stowaways.

## 0.1 (30 December 2026)
- No VIG, no founder names, no built-in list of drivers who are asked first.
- Gifts: a small gift for the rider with the fare, told in the driver's note.
  It is split off your stack by itself; you pick how many each rider gets.
- While Wuber itself is on, Warmo joins no channel, so the two do not take each other's.
- Scroll bars can be dragged.
- One look: the themes, moving skins, custom looks and the quick setup are gone.
- New name, icon, minimap button and header picture (Shuklock's own art). No links to wuber.io, no "newer Wuber" notice.

Other parts: localisation code and dock places from Polestar (GPL-3.0).
