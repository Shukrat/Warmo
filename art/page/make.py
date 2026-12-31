"""CurseForge page for Warmo: page.html (what gets pasted) and index.html (preview with a copy button)."""
import base64, html, io
from PIL import Image
BG,LINE,IN,TX,GOLD,CODE="#17131f","#8a5cc8","#3f3158","#ece6f5","#e8b448","#2a2138"
code=lambda s:f'<code style="background-color:{CODE};color:#ffd98a;">{s}</code>'
P=lambda s:f'<p style="color:{TX};margin:0 0 10px 0;">{s}</p>'
T=f'<table style="width:100%;border-collapse:collapse;background-color:{BG};border:2px solid {LINE};margin:0 0 16px 0;"><tbody>'
box=lambda *p:T+f'<tr><td style="background-color:{BG};padding:14px 16px;border:0;vertical-align:top;color:{TX};">'+"".join(map(P,p))+'</td></tr></tbody></table>'
rows=lambda r:T+"".join(f'<tr><td style="background-color:{BG};width:32%;padding:9px 16px;border:1px solid {IN};vertical-align:top;color:{GOLD};"><strong>{a}</strong></td><td style="background-color:{BG};padding:9px 16px;border:1px solid {IN};vertical-align:top;color:{TX};">{b}</td></tr>' for a,b in r)+'</tbody></table>'
H=lambda s:f'<h2 style="text-align:center;">{s}</h2>'
link=lambda n,u:f'<a href="{u}" style="color:{GOLD};"><strong>{n}</strong></a>'
CF="https://www.curseforge.com/wow/addons/"
out=[
box("Warmo is for booking warlock summons, and for giving them. If you need a ride, it lists the warlocks who are open, where they are and what they charge. If you’re the warlock, one button does most of the work.",
 f"It’s based on {link('Wuber',CF+'wuber')} by Anita Lift and uses the same network, so people on Warmo and people on Wuber can see and book each other. I took out VIG and the founders list, so no driver gets a special look or is asked first, and I replaced the phone with a normal window.",
 "Only run one of the two. If Wuber is still on, Warmo stays off the network until you turn Wuber off."),
H("Getting a summon"),
box("Open Warmo and pick where you want to go. You can search for a town, a dungeon, a zone or a driver’s name."),
rows([("Drivers","Each one shows the place, the wait, the fare and the gift if they give one. Sort by cheapest or quickest."),
 ("Booking","Click a driver and book. Warmo accepts their group invite for you, and tells you when you’re invited and when the summon is ready."),
 ("Nobody there","Tell me lets you know when a driver opens at that place. Ask puts your request out so drivers can offer."),
 ("Warlocks in chat","Warlocks who only advertise in chat are listed too."),
 ("Paying","The fare is shown under the trade window, with a warning if it isn’t your driver you’re trading. You put the gold in yourself. After you’ve paid, Warmo thanks the driver and leaves the group."),
 ("Drivers you know","Favorite the ones you like and block the ones you don’t.")]),
H("Giving summons"),
box("Set your fare, then click the orb to open. From there the orb does whatever comes next: invite the rider, target and summon them, open the trade.",
 "You still need two people to click the portal, so riders can’t book you until your clickers are there.",
 "You always accept the trade yourself. The game doesn’t let addons do that.",
 "The first time you open the Drive tab it walks you through a ride, so you can see how it works before anyone books you."),
rows([("Your riders","Everyone in line, with the step they’re on: Invited, Waiting, Summoned, Trading or Paid. Each has one button that whispers the right line for that step."),
 ("Fares","Every place keeps its own fare. The lowest you can charge is 1g. You can see what other drivers near you are charging."),
 ("Gifts","Give riders something with their summon, like water or food. You pick what and how many, and Warmo splits it off your stack and puts it in the trade."),
 ("Can they see me","A line at the top says whether riders can see you, how many are looking, and where they want to go."),
 ("Requests in chat","If someone asks in public chat for a summon to where you are, Warmo whispers them back once. Inviting them by itself is off by default."),
 ("Raids","Whispers the raider when their summon starts and asks the raid to click the portal."),
 ("Pausing","It pauses when you’re away, in an instance or on a flight.")]),
H("Crew"),
box("If you drive with friends, invite them all with one click. You can take turns summoning, get called when there’s a portal to click, and see each person’s share of the gold. If you’re short a clicker, it helps you find one."),
H("Gold"),
box("What you’ve made driving and what you’ve spent riding, with every ride listed."),
H("Moving things around"),
box("Drag the orb wherever you want it. Shrink the window and only the orb stays. There’s a minimap button too, and you can turn that off."),
H("Settings"),
box(f"Type {code('/warmo')} to open the window and click the cog. Every message it sends can be changed, for riders, for your group and for chat."),
rows([("On by default","Inviting riders who book or whisper you, opening the trade when they land, removing them after they’ve paid, and blocking riders who leave without paying."),
 ("Off by default","Inviting people straight from public chat, free rides for your guild, and counting a smaller payment as paid."),
 ("Coming from Wuber","Leave Wuber on the first time you log in with Warmo and it copies your settings and history. Then turn Wuber off.")]),
H("Credit and license"),
box("Warmo is a modified version of Wuber 3.0.3 by Anita Lift, who built the network and most of what runs underneath. This version isn’t made or supported by Anita, so bring any problems to me.",
 "It’s under the GNU General Public License, version 3, same as Wuber. The license and a list of what I changed are in the download, and the source is on <a href=\"https://github.com/Shukrat/Warmo\" style=\"color:#e8b448;\">GitHub</a>."),
H("My other addons"),
rows([(link("Warlock Kit",CF+"warlock-kit"),"Stones, demons, summons and shards around one orb."),
 (link("Mage Kit",CF+"mage-kit"),"The same idea, for mages."),
 (link("Camping Kit",CF+"camping-kit"),"Your camp items in one place, and a reminder when the camping buff runs out."),
 (link("First Aid Kit",CF+"first-aid-kit"),"Potions, bandages and cures."),
 (link("Consumables Manager",CF+"consumables-manager"),"Elixirs, flasks and food, in sets.")]),
f'<table style="width:100%;border-collapse:collapse;background-color:{GOLD};border:2px solid {GOLD};margin:0 0 16px 0;"><tbody><tr><td style="background-color:{GOLD};padding:22px 16px;border:0;text-align:center;color:#17131f;"><p style="color:#17131f;margin:0 0 8px 0;"><a href="https://ko-fi.com/shuklock" style="color:#17131f;"><strong><span style="font-size:26px;">☕ Support me on Ko-fi</span></strong></a></p><p style="color:#17131f;margin:0;">I make these addons out of a love for WoW. They’re free, and a coffee is always appreciated.</p></td></tr></tbody></table>',
]
page="\n".join(out)
open("page.html","w").write(page)
SUM="Book a warlock summon, or give them. See who’s open, where, the wait and the fare, and drive with one button that invites, summons and opens the trade. Works with Wuber."
open("summary.txt","w").write(SUM)
b=io.BytesIO(); Image.open("../icon.png").resize((144,144),Image.LANCZOS).save(b,"PNG"); ic=base64.b64encode(b.getvalue()).decode()
open("index.html","w").write(f'''<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Warmo page preview</title>
<style>:root{{color-scheme:dark}}*{{box-sizing:border-box;min-width:0}}body{{margin:0;background:#0d0d0d;color:#e5e5e5;font:16px/1.55 Lato,system-ui,sans-serif}}
#t{{position:sticky;top:0;background:#262626;padding:12px 16px;display:flex;flex-wrap:wrap;gap:12px;align-items:center;z-index:2}}#s{{flex:1 1 160px}}button{{min-height:44px;padding:0 18px;border:0;background:#f16436;color:#000;font:700 16px Lato,system-ui,sans-serif}}
main{{max-width:868px;margin:auto;padding:16px}}.top{{display:flex;gap:16px;align-items:center;margin:8px 0 24px}}.top img{{width:72px;height:72px;flex:none}}h1{{font-size:24px;margin:0 0 4px}}.top p{{margin:0}}h2{{font-size:24px;line-height:1.25;margin:28px 0 14px}}td{{overflow-wrap:anywhere}}textarea{{width:100%;height:160px;font-size:16px}}button:focus-visible{{outline:3px solid #fff}}</style></head><body>
<div id="t"><span id="s" role="status">Preview at CurseForge width</span><button data-c="u">Copy summary</button><button data-c="h">Copy page HTML</button></div>
<main><div class="top"><img alt="Warmo icon" src="data:image/png;base64,{ic}"><div><h1>Warmo</h1><p>{SUM}</p></div></div>
{page}
<textarea id="u" hidden readonly aria-label="Summary">{html.escape(SUM)}</textarea><textarea id="h" hidden readonly aria-label="Page HTML">{html.escape(page)}</textarea></main>
<script>document.querySelectorAll('button').forEach(b=>b.onclick=async()=>{{const h=document.getElementById(b.dataset.c),s=document.getElementById('s');try{{await navigator.clipboard.writeText(h.value);s.textContent=b.dataset.c=='u'?'Summary copied':'Copied. Paste into the source view.'}}catch(e){{h.hidden=false;h.scrollIntoView();h.select();s.textContent='Copy it from the box below.'}}}})</script></body></html>''')
print(len(SUM),len(page))
