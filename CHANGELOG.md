## 1.0.6

- After you receive a summon the window closes by itself, also when you didn't book it through Warmo. Only the orb stays while you still have to pay. Once you have, it says welcome for ten seconds, and a click on it lets you rate the ride. Nothing changes for you while you're driving.
- The shrunk orb always has an X now, also while you're driving or riding. It only puts the orb away: you keep driving, and your ride goes on. The orb comes back when there's something to click, like a rider to summon or a summon to accept.
- Each character keeps its own place for the minimap button, as it already did for the window and the orb. Until you move it, it stays where it was.

## 1.0.5

- Ride has two views now, Places and Drivers.
- Places: pick where you want to go and press "Summon me". Warmo asks the drivers there one after another until somebody says yes. You see who's being asked and who's next, and you can skip ahead or cancel.
- Click a place's name to set the most you'd pay.
- If nobody can take you, Warmo says why for each driver. From there you can ask again, get told when somebody can, or say what you'd pay.
- Drivers: everybody who's open, by zone and then by town or dungeon, for when you want somebody in particular. At each place your favorites come first, then drivers you've ridden with, then the others in random order. Click a heading to fold it away. Search by name or place.
- Nothing offers you a ride to where you already are. That place says "You're here" instead.
- New gear in the bottom left corner of the window for the settings.
- New setting under Settings > Look: "Text size". Normal is what you have now, and there are two bigger ones.
- Drive shows how long you've been driving this session, next to today's gold. Breaks don't count, and a /reload doesn't reset it.
- Drive, Fare: new "Refresh" button above the drivers near you. It asks each of them what they charge right now, whether they use Warmo, Wuber or Wyft. The list also shows how old each fare is and what it was before somebody changed it.
- Places says "Set limit" under the price, so you can see where to set the most you'd pay.
- Fixed: the "Next" button on a rider who was already in your group whispered "I'll invite you as soon as there is room". The button is called "Next up" now and summons them before the others, without a whisper. For a rider who waits for room, the whisper is right, and that button is called "Tell them".
- The settings "Which first" and "Show my favorite drivers first" are gone.
- No built-in priority. Warmo never used Wuber's founder names, built-in drivers or VIG marks, and now the code for them is gone too.
- With the addon Farewatch installed, Warmo keeps listening to drivers while its window is closed. It sends nothing for that.

## 1.0.4

- Fixed: the silver box was too narrow for two digits when typing a fare. It's wider now, and so is the gold one.
- Warmo uses Wyft's channels the way Wuber uses its own. Drivers hold a second channel in reserve, riders who get no answer look at the next few channels, and a full first channel is tried again after a minute or two instead of much later.
- Fixed: riders who could only reach Wyft's channel saw old fares and waits from busy drivers. They also find drivers sooner.
- Fixed: with Wuber on as well, Warmo told Wuber's riders that you were closed. With Wyft on as well, the two kept pulling each other out of the channels. Warmo now stays quiet beside either one and tells you to turn one off.
- Warmo tells you in chat when a newer version is out, once a day at most. Turn it off under Settings > Look. `/warmo version` shows your version and how many players on Warmo you've come across.
- With nobody driving, an open window now joins and leaves about half as many hidden channels. The search is as quick as before for the first two minutes, then slows down.
- Finding a driver through a channel's member list works on Wyft's channels too.
- Friends and guards in your group: the X beside somebody who never asked for a ride now only takes them off the list. The orb no longer asks you to remove them. For a rider you took off the list, "Keep them" on the Drive tab stops the orb asking.
- New setting under Settings > Getting riders: "List everybody who joins my group". Turn it off and only people who asked for a ride are listed.
- When a clicker logs off and riders can't see you any more, the Drive tab offers "Stay on the list". That's the setting "Keep driving with clickers offline" under Settings > Crew. Riders see you as busy and can still book.
- Fixed: busy drivers who still had room were missing from the Ride tab, or said "group is full". They're listed after the open ones now.
- Fixed: a rider's note was missing from the tooltip on the Drive tab.
