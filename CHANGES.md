# Warmo

Warmo is a modified version of **Wuber 3.0.3** by Anita Lift (https://github.com/WuberAddon/wuber), changed in December 2026.
Both are under the GNU General Public License, version 3 only (see `LICENSE`). Warmo is not made or endorsed by Wuber's author.
It speaks Wuber's network, so everybody on it can see and book each other. Run only one of them.

## 1.0.6
- `Kit/Ride.lua`, `Kit/Shell.lua`: after the landing the window is put away (`K.PutAway`), and the welcome goes after ten seconds instead of two minutes, or later while the mouse is on the page. A summon taken without a booking here does the same. `Dev/smoke_end.lua` takes whole rides to each of their ends.
- `K.Hide` (Kit/Shell.lua): the X under the orb while driving or riding. The orb's plan is made all the same, and its look "click" or "portal" with other words than when it was put away shows it again.
- The minimap button's place is kept per character (`K.Char().minimapAngle`, Kit/Shell.lua); `W.db.minimapAngle` is only read, for who has none. New `Dev/smoke_alts.lua`.

## 1.0.5
- Ride in two views (Kit/Ride.lua). Places books through the engine's own `W.Booking`, which no page of Warmo used before. Who is asked, and in which
  order, is Wuber's rule unchanged (Net/DriverList.lua), and so is every message. Drivers lists who is open by zone and place, and there: favorites,
  drivers ridden with (`W.RodeWith`), then a lot drawn each session. The fare has no part in that order.
- `W.Booking.Next` (Net/Rides.lua): the rider goes on to the next driver before the 20 s are over. The driver gets the usual cancel, and it
  doesn't count as having let the rider down. `W.Booking.State` also says which driver it is at, and why the others didn't work out.
- Gone from the code: VIG marks and their proofs (Net/Vig.lua, Core/Proof.lua), the numbered first drivers (Core/PioneerList.lua), the founders
  (`W.CREATOR`, their directory and the announces to them) and the built-in names asked who drives (`W.SEEDS`). All of it was empty or switched off
  before. Its 334 lines in the language files went too. Messages keep their shape: the fields for those marks stay empty, and a VIG proof from a Wuber is heard and ignored.
- A newer version of Warmo is believed when two players or more say so, and nobody's word counts for more.
- Wuber's second channel over the in-game community "Wuber" is gone from the code. It was switched off: the game takes addon messages there and
  delivers none. Its online members are still asked by whisper who drives (`W.CommunityOnline`, new `Dev/smoke_community.lua`).
- Text size (Kit/Look.lua): `K.SetTextPlus`, 0 to 2, kept in `W.db.warmo.textPlus`. Words under 16 grow by it; one that would no longer fit its place
  goes back a size. The orb's own numbers don't change (`K.SetFont`).
- The button on a rider's row (Kit/Drive.lua, `buttonOf`): "next" is whispered to a rider in the line alone. For one in the group it is
  `DR.SetPriority`, as in Wuber, and the rider the orb has gets no button.
- `W.AskFares` (Net/Discovery.lua): the drivers in the fare panel are asked by whisper with the usual Q, which Wuber and Wyft answer with their D.
  Nothing new goes over the network. 12 at most, nobody twice within 5 s, and the button rests for 15 s.
- While the global `FarewatchListens` is true (the addon Farewatch sets it), Warmo stays in its channels as with a bell on: it hears, and sends
  nothing (`Mod.role`, Net/ChannelSlots.lua). Without Farewatch nothing changes.

## 1.0.4
- The boxes a fare is typed in are wider, so two digits of silver fit (`Canvas:Coins`, Kit/Look.lua).
- `Net/Wyft.lua` rewritten: Wyft's channels are held, asked and spoken on by Wuber's rules, with the times and limits read from Net/ChannelSlots.lua,
  Net/Channels.lua and Net/ChannelScale.lua. It was a port of Wyft's `Net/Listen.lua`, with rules of its own. New there: LIVE and NEXT for
  drivers, the ladder for names that fail, the look back at the first name, the second try before a name counts as silent, the riders' question on a new
  name and their look at the next three, and the wait on a busy name. Wyft's backup channels (WyftStop) are not used.
- What is said there has its own allowance, 4 in 60 s, as Wuber's copies on its second name have (`mayTransmit`, Net/Channels.lua). It shared
  Wuber's 6 a minute before and got nothing once 4 of those were used.
- The 45 s that Wyft's channel waits for ours now apply only when fewer than 8 places of the channel list are free for ours.
- Beside Wuber or Wyft (`W.OtherCopy`, Core/Base.lua) Warmo joins, sends, hears and drives nothing. It went on answering whispers before.
- Warmo's own version goes along in messages that are sent anyway: D field 37 and Q field 12, "m1.0.4" (`W.WarmoTag`, Core/Base.lua). Wuber and Wyft
  don't read those fields. In a D it only takes what room everything else leaves. Net/Update.lua now follows Warmo's versions, by Wuber's
  rules on who is believed, and no longer Wuber's. New: `/warmo version`.
- The search through the backup channels (`PACE_SILENT`, `PACE_BLOCKED`, `MIX`, Net/ChannelSpread.lua): as quick as Wuber's for two minutes, then one
  look a minute (one in 30 s when the first channels fail), and the first 40 looks all go to the 100 names where drivers normally stand.
- The member lists (Net/Members.lua): Wyft's channels too, never a channel that refused the player, each channel once in 2 minutes.
- A driver heard on Wyft's channels who doesn't say they run Warmo is taken for a Wyft, whatever version they say (`W.WyftDriver`).
- People in the group who never asked (`DR.JustHere`, Drive/Queue.lua): the X marks them "not a rider" (`DR.NotRider`), where a dropped rider is offered
  for removal. DROP carries "friend" in its second field for that, so Warmo crew windows do the same; Wuber ignores the field. Booking through an addon
  lifts the mark. "Keep them" (`DR.Strays`, `DR.KeepHere`) does it for any rider taken off the list.
- New option `listAll`, on by default: off, the captain's window lists only who asked, rode within the hour or owes (`DR.SyncRoster`).
- `DR.CrewOffNames` (Drive/Service.lua): the Drive tab offers `clickersOffline` when a clicker's logout is what closed the service.
- The Ride tab lists busy drivers with free seats, as Wuber does. It hid them together with full groups.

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
