P,R,S,D=['/_blob/'+i for i in('2e5c9a43a62151598ff5a11ea2eead22','0afe4e36841e331f8a1780d76f804b3f','5e27fcf4ecffc51b98a29be3b3c36633','585ecd6ecf110b00dc5b155123480c99')]
CSS='''body{margin:0;background:#2b3029}
a{color:#D9B559}a:hover{color:#FFE09A}
button{font-family:inherit;cursor:pointer}
button:focus-visible,a:focus-visible,input:focus-visible{outline:2px solid #FFD98A;outline-offset:2px}
::-webkit-scrollbar{width:10px}
::-webkit-scrollbar-track{background:transparent}
::-webkit-scrollbar-thumb{background:rgba(199,163,77,.65);border-left:6px solid #0B080E}
::-webkit-scrollbar-thumb:hover{background:#C7A34D;border-left-width:4px}
@keyframes spin{to{transform:rotate(-360deg)}}
@keyframes beat{50%{opacity:.35}}
@media (prefers-reduced-motion: reduce){.mv{animation:none !important}}
.gb{background:rgba(0,0,0,.55);border:1px solid rgba(199,163,77,.6);border-radius:3px;color:#FFD25A}
.gb:hover{background:rgba(199,163,77,.18)}
.ic{width:38px;height:38px;background:none;border:0;color:#C9B27A;display:inline-flex;align-items:center;justify-content:center}
.ic:hover{color:#FFE09A}
'''
def page(title,body,script,w,h,css=''):
    return f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Marcellus&family=Inter:wght@400;500;600;700&display=swap">
<style>
{CSS}{css}</style>
</helmet>
{body}
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":{w},"height":{h}}}}}'>
class Component extends DCLogic {{
{script}
}}
</script>
</body>
</html>
'''
def svg(p,s=20): return f'<svg width="{s}" height="{s}" viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true">{p}</svg>'
GEAR=svg('<circle cx="10" cy="10" r="3"/><path d="M10 2v3M10 15v3M2 10h3M15 10h3M4.3 4.3l2.2 2.2M13.5 13.5l2.2 2.2M4.3 15.7l2.2-2.2M13.5 6.5l2.2-2.2"/>')
X=svg('<path d="M5 5l10 10M15 5L5 15"/>',18); MIN=svg('<path d="M4 14h12"/>'); 
def head(cur,shrink=True):
    def tab(n,f):
        st='padding:14px 10px;font-size:17px;line-height:20px;'
        return f'<div style="{st}color:#FFD25A;box-shadow:inset 0 -2px 0 #FFD98A">{n}</div>' if n==cur else f'<a href="{f}" style="{st}color:#B9B0A0;text-decoration:none">{n}</a>'
    return f'''<div style="display:flex;align-items:center;height:48px;padding:0 4px 0 6px;box-shadow:inset 0 -1px 0 rgba(199,163,77,.35)">
{tab('Ride','Ride.dc.html')}{tab('Drive','Main.dc.html')}
<div style="flex:1"></div>{tab('Crew','Crew.dc.html')}{tab('Gold','Gold.dc.html')}
<a href="Settings.dc.html" aria-label="Settings" class="ic" style="width:32px">{GEAR}</a>
<a href="Compact.dc.html" aria-label="Shrink to the orb" class="ic" style="width:32px">{MIN}</a>
</div>'''
PANEL='background:rgba(11,8,14,.95);border:1px solid #C7A34D;border-radius:6px;box-shadow:0 0 0 1px #000,0 12px 30px rgba(0,0,0,.5)'
def orb(size,click,inner,label):
    i=round(size*.795);o=round((size-i)/2)
    return f'''<button onClick="{{{{{click}}}}}" aria-label="{{{{{label}}}}}" style="position:relative;width:{size}px;height:{size}px;padding:0;border:0;border-radius:50%;background:none;box-shadow:{{{{glow}}}}">
<img src="{S}" alt="" style="position:absolute;left:0;top:0;width:{size}px;height:{size}px">
<img class="mv" src="{P}" alt="" style="position:absolute;left:{o}px;top:{o}px;width:{i}px;height:{i}px;opacity:{{{{lit}}}};animation:spin {{{{turn}}}} linear infinite">
<img src="{R}" alt="" style="position:absolute;left:0;top:0;width:{size}px;height:{size}px">
{inner}
</button>'''
COUNT='<span style="position:absolute;left:50%;bottom:4px;transform:translateX(-50%);min-width:26px;padding:3px 9px;border-radius:14px;background:#0B080E;border:1px solid #C7A34D;font-size:17px;font-weight:700;color:#fff">{{shards}}</span>'
DIV=f'<img src="{D}" alt="" style="display:block;width:100%;height:22px;object-fit:cover">'
SLOT='width:{s}px;height:{s}px;border-radius:50%;box-sizing:border-box;border:2px solid {c};box-shadow:0 0 0 2px #000,inset 0 0 0 2px #000;background:radial-gradient(circle at 35% 30%,#3a3d47,#17181d);display:flex;align-items:center;justify-content:center;flex:none'
def slot(s,c,x,ink='#ECE6DA',fs=18): return f'<span style="{SLOT.format(s=s,c=c)};font-size:{fs}px;font-weight:700;color:{ink}">{x}</span>'
PIN=svg('<path d="M10 18s-6-5.6-6-10a6 6 0 0 1 12 0c0 4.4-6 10-6 10z"/><circle cx="10" cy="8" r="2"/>',26)
COIN=svg('<circle cx="10" cy="10" r="7"/><path d="M10 6.5v7M7.5 8.5h5"/>',26)
GIFT=svg('<path d="M3 8h14v3H3zM4.5 11v6h11v-6M10 8v9M10 8C8 3 4 5 6 8M10 8c2-5 6-3 4 0"/>',26)
def bar(key,icon,cap,val,more=''): return f'''<button onClick="{{{{{key}.go}}}}" aria-expanded="{{{{{key}.on}}}}" style="flex:1;min-width:0;display:flex;align-items:center;gap:10px;padding:8px 6px;border:0;border-radius:6px;text-align:left;color:#FFD25A;background:{{{{{key}.bg}}}};box-shadow:{{{{{key}.edge}}}};opacity:{{{{{key}.dim}}}}">
<span style="{SLOT.format(s=52,c='{{'+key+'.rim}}')};color:{{{{{key}.ico}}}}">{icon}</span><span style="min-width:0"><span style="display:block;font-size:14px;color:{{{{{key}.cap}}}}">{cap}</span><span style="display:block;font-size:17px;font-weight:600;color:#fff;white-space:nowrap">{val}</span>{more}</span></button>'''
def tradebox(act,extra=''): return f'''<div style="{extra}border:1px solid #6E6E76;border-radius:4px;background:#1B1B1F;box-shadow:0 10px 30px rgba(0,0,0,.7);padding:12px 16px 16px">
<div style="font-size:14px;color:#B4B4BC">The game's trade window</div>
<div style="display:flex;gap:16px;padding:10px 0 14px"><div style="flex:1"><div style="font-size:15px;color:#B4B4BC">You give</div><div style="font-weight:600;color:#fff;padding-top:3px">Powerful Poultice</div></div><div style="flex:1"><div style="font-size:15px;color:#B4B4BC">You get</div><div style="font-weight:600;color:#FFE09A;padding-top:3px">1g 50s</div></div></div>
<div style="display:flex;align-items:center;gap:14px"><span style="flex:1;font-size:15px;color:#8ED1A5">Right fare, gift is in</span><button onClick="{{{{{act}}}}}" class="mv" style="width:130px;height:44px;border:1px solid #FFD25A;border-radius:3px;background:#5A1712;color:#FFD25A;font-size:17px;font-weight:600;box-shadow:0 0 20px 5px rgba(255,210,90,.65)">Trade</button></div>
</div>'''
main=f'''<div style="width:640px;height:894px;box-sizing:border-box;padding:92px 24px 0;position:relative;background:#2b3029;font-family:Inter,system-ui,sans-serif;font-size:18px;color:#ECE6DA">
<div style="{PANEL};height:778px;display:flex;flex-direction:column">
{head('Drive',True)}
<div style="display:flex;justify-content:space-between;height:86px;padding:18px 24px 0;box-sizing:border-box">
<a href="Gold.dc.html" style="width:150px;text-decoration:none"><span style="display:block;font-size:14px;color:#A89F8E">Today</span><span style="display:block;font-size:22px;font-weight:600;color:#fff">{{{{gold}}}}</span><span style="display:block;font-size:14px;color:#D9B559;text-decoration:underline">History</span></a>
<div style="width:150px;text-align:right"><div style="font-size:14px;color:#A89F8E">Riders</div><div style="font-size:22px;font-weight:600;color:#fff">{{{{count}}}}</div></div>
</div>
<div style="text-align:center;padding-top:10px">
<h1 style="margin:0;font-family:Marcellus,serif;font-weight:400;font-size:30px;line-height:38px;color:#FFD25A">{{{{title}}}}</h1>
<div style="font-size:16px;line-height:22px;color:#B9B0A0">{{{{sub}}}}</div>
</div>
<div style="padding:8px 60px 4px">{DIV}</div>
<sc-if value="{{{{open}}}}" hint-placeholder-val="{{{{false}}}}">
<div style="flex:1;position:relative;margin:0 14px 12px;padding:0 10px;border:1px solid #FFD25A;border-radius:6px;background:#17111C">
<div style="display:flex;align-items:center;gap:10px;height:52px;padding:0 0 0 6px;margin-bottom:4px;box-shadow:inset 0 -1px 0 rgba(255,210,90,.45)"><span style="display:inline-flex;color:#FFD25A"><sc-if value="{{{{isPlace}}}}" hint-placeholder-val="{{{{false}}}}">{PIN}</sc-if><sc-if value="{{{{isFare}}}}" hint-placeholder-val="{{{{true}}}}">{COIN}</sc-if><sc-if value="{{{{isGift}}}}" hint-placeholder-val="{{{{false}}}}">{GIFT}</sc-if></span><h2 style="margin:0;flex:1;font-size:19px;font-weight:600;color:#FFD25A">{{{{heading}}}}</h2>
<sc-if value="{{{{isFare}}}}" hint-placeholder-val="{{{{true}}}}"><span style="display:flex;align-items:center;gap:8px"><button onClick="{{{{cheaper}}}}" aria-label="Lower my fare" class="gb" style="width:36px;height:36px;font-size:18px">&minus;</button><span style="width:66px;text-align:center;font-weight:600;color:#fff">{{{{fare}}}}</span><button onClick="{{{{dearer}}}}" aria-label="Raise my fare" class="gb" style="width:36px;height:36px;font-size:18px">+</button></span></sc-if>
<sc-if value="{{{{isGift}}}}" hint-placeholder-val="{{{{false}}}}"><span style="display:flex;align-items:center;gap:8px"><span style="font-size:15px;color:#A89F8E">Each</span><button onClick="{{{{fewer}}}}" aria-label="Fewer" class="gb" style="width:36px;height:36px;font-size:18px">&minus;</button><span style="width:26px;text-align:center;font-weight:600;color:#fff">{{{{many}}}}</span><button onClick="{{{{extra}}}}" aria-label="More" class="gb" style="width:36px;height:36px;font-size:18px">+</button></span></sc-if>
<button onClick="{{{{shut}}}}" aria-label="Back to riders" class="ic" style="width:32px">{X}</button></div>
<sc-for list="{{{{areas}}}}" as="g" hint-placeholder-count="2">
<div>
<div style="height:30px;padding:9px 10px 0;box-sizing:border-box;font-size:14px;line-height:16px;color:#A89F8E">{{{{g.place}}}}</div>
<sc-for list="{{{{g.list}}}}" as="d" hint-placeholder-count="4">
<div style="display:flex;align-items:center;gap:12px;height:44px;padding:0 10px;border-radius:4px;background:{{{{d.bg}}}}">
<span style="{SLOT.format(s=34,c='{{d.rim}}')};font-size:15px;font-weight:700;color:{{{{d.rim}}}}">{{{{d.letter}}}}</span>
<span style="flex:1;min-width:0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis"><span style="font-weight:600;color:{{{{d.ink}}}}">{{{{d.name}}}}</span><span style="font-size:15px;color:#A89F8E">&nbsp; {{{{d.about}}}}</span></span>
<span style="font-weight:600;color:#FFE09A">{{{{d.fare}}}}</span>
</div>
</sc-for>
</div>
</sc-for>
<span aria-hidden="true" style="position:absolute;left:{{{{notch}}}};bottom:-8px;width:14px;height:14px;transform:rotate(45deg);background:#17111C;border:solid #FFD25A;border-width:0 1px 1px 0"></span>
</div>
</sc-if>
<sc-if value="{{{{far}}}}" hint-placeholder-val="{{{{true}}}}">
<div style="flex:1;padding:0 18px">
<sc-if value="{{{{none}}}}" hint-placeholder-val="{{{{false}}}}"><div style="padding:30px 20px;text-align:center;color:#B9B0A0;line-height:1.5">{{{{empty}}}}</div></sc-if>
<sc-for list="{{{{riders}}}}" as="r" hint-placeholder-count="4">
<div style="border-radius:4px;background:{{{{r.bg}}}}">
<div style="display:flex;align-items:center;gap:12px;height:64px;padding:0 2px 0 10px">
<span style="{SLOT.format(s=42,c='{{r.color}}')};font-size:17px;font-weight:700;color:{{{{r.color}}}}">{{{{r.letter}}}}</span>
<div style="flex:1;min-width:0"><div style="display:flex;align-items:baseline;gap:8px"><span style="font-weight:600;color:{{{{r.color}}}}">{{{{r.name}}}}</span><span style="font-size:15px;color:#A89F8E">{{{{r.fare}}}}</span></div>
<div style="font-size:15px;color:{{{{r.ink}}}};white-space:nowrap;overflow:hidden;text-overflow:ellipsis">{{{{r.state}}}}</div></div>
<div style="width:88px;flex:none"><div style="font-size:14px;font-weight:600;color:{{{{r.ink}}}};padding-bottom:6px">{{{{r.stage}}}}</div><div style="display:flex;gap:4px"><sc-for list="{{{{r.pips}}}}" as="k" hint-placeholder-count="5"><span style="flex:1;height:5px;background:{{{{k}}}}"></span></sc-for></div></div>
<button onClick="{{{{r.send}}}}" title="{{{{r.line}}}}" aria-label="{{{{r.say}}}}" class="gb" style="width:88px;height:44px;margin-left:2px;font-size:16px;font-weight:600;color:{{{{r.wink}}}};border-color:{{{{r.rim}}}}">{{{{r.word}}}}</button>
<button aria-label="Remove rider" class="ic" style="width:32px">{svg('<path d="M6 6l8 8M14 6l-8 8"/>',16)}</button>
</div>
</div>
</sc-for>
</div>
</sc-if>
<div style="display:flex;gap:6px;padding:8px 14px;border-top:1px solid rgba(199,163,77,.3)">
{bar('sPlace',PIN,'Summon to',"Light's Hope")}{bar('sFare',COIN,'Fare','{{fare}}','<span style="display:block;font-size:14px;color:#C9A2F2;white-space:nowrap">others 1g 40s-2g</span>')}{bar('sGift',GIFT,'Gift','{{giftWord}}')}
</div>
<div style="display:flex;gap:10px;padding:0 20px 16px">
<button onClick="{{{{pause}}}}" class="gb" style="flex:1;height:44px;font-size:17px">{{{{pauseWord}}}}</button>
<button onClick="{{{{stop}}}}" class="gb" style="flex:1;height:44px;font-size:17px">{{{{stopWord}}}}</button>
</div>
</div>
<div style="position:absolute;left:215px;top:12px;width:210px;height:210px">
{orb(210,'next','<span style="position:absolute;left:0;right:0;top:84px;font-size:30px;font-weight:700;color:#fff;text-shadow:0 0 6px #000,0 2px 4px #000">{{mid}}</span>'+COUNT,'title')}
</div>
<sc-if value="{{{{trading}}}}" hint-placeholder-val="{{{{false}}}}">{tradebox('accept','position:absolute;left:110px;top:470px;width:420px;box-sizing:border-box;')}</sc-if>
</div>'''
mainjs='''state = { step: 2, paused: false, sent: {}, part: 'NEAR', cost: 150, many: 1 };
renderVals() {
const p = this.state.paused, n = this.state.step;
const S = [
['Go online', "riders can't see you yet", '.12', '40s', '0 0 0 rgba(0,0,0,0)', ''],
['Waiting for riders', 'they come in by themselves', '.5', '30s', '0 0 0 rgba(0,0,0,0)', ''],
['Summon Harlan', 'click the orb, or press your key', '.9', '12s', '0 0 34px 6px rgba(255,210,90,.6)', ''],
['Click the portal', 'Harlan is being summoned', '1', '4s', '0 0 44px 12px rgba(168,92,240,.8)', ''],
['Harlan is paying', 'click Trade in the trade window', '.25', '40s', '0 0 0 rgba(0,0,0,0)', '1g 50s']
];
const s = p && n ? ['Paused', 'no new riders until you go on', '.12', '40s', '0 0 0 rgba(0,0,0,0)', ''] : S[n];
const stages = ['Invited', 'Waiting', 'Summoned', 'Trading', 'Paid'];
const words = ['Nudge', 'Next', 'Remind', 'Remind', 'Thank'];
const row = (name, color, k, state, on) => { const key = name + k, sent = !!this.state.sent[key];
const line = [`Saw you need a summon to Light's Hope - it's 1g 50s. Accept the invite and we'll bring you right over!`, `You're next, ${name}! Get ready.`, `Welcome to Light's Hope, ${name}! Your ride was 1g 50s - please open trade. Thank you!`, `Welcome to Light's Hope, ${name}! Your ride was 1g 50s - please open trade. Thank you!`, `Thank you, ${name}! Enjoy Light's Hope.`][k], casting = state === 'Portal is open';
return { name, color, letter: name[0], fare: k === 4 ? '' : '1g 50s', stage: stages[k], state: sent && k === 4 ? 'Thanked, leaves the list soon' : state, ink: k === 4 ? '#B9B0A0' : on ? '#FFE09A' : '#D9CFB8', bg: on ? 'rgba(199,163,77,.13)' : 'transparent',
pips: stages.map((_, i) => i <= k ? (k === 4 ? '#8C7A4C' : '#FFD25A') : '#3A3340'), word: sent ? 'Sent' : casting ? 'Greet' : words[k], wink: sent ? '#A89F8E' : '#FFD25A', rim: sent ? 'rgba(199,163,77,.2)' : 'rgba(199,163,77,.6)', line: casting ? `Summoning you to Light's Hope now - please accept the summon! The ride is 1g 50s.` : line, say: words[k] + ' ' + name,
send: () => this.setState({ sent: { ...this.state.sent, [key]: true } }) }; };
const riders = n < 2 ? [] : [row('Harlan', '#D9AE82', [1, 2, 3][n - 2], ['Next up', 'Portal is open', '1g 50s in the trade'][n - 2], true), row('Brannock', '#FFF27A', 0, 'Not accepted yet', false), row('Ysolde', '#5FD0F0', 2, 'Landed, no trade yet', false), row('Corvane', '#C9A2F2', 4, 'Left the group', false), row('Tamsin', '#B5E07A', 4, 'Left the group', false)];
const money = (c) => [c >= 100 ? Math.floor(c / 100) + 'g' : '', c % 100 ? c % 100 + 's' : ''].filter(Boolean).join(' ');
const other = (name, cost, about) => ({ name, cost, about, fare: money(cost), letter: name[0], bg: 'transparent', rim: '#A9AAF7', ink: '#fff' });
const fares = [{ place: "Drivers at Light's Hope", list: [other('Grim Rides', 140, '1 waiting'), other('Harlan', 150, 'no wait'), other('Pell', 200, 'no wait, gift: Free water'), { ...other('You', this.state.cost, 'gift: Powerful Poultice'), me: 1, bg: 'rgba(199,163,77,.13)', rim: '#FFD25A', ink: '#FFD25A' }].sort((a, b) => a.cost - b.cost || (a.me ? -1 : b.me ? 1 : 0)) }, { place: 'Elsewhere in Eastern Plaguelands', list: [other('Corvane', 200, 'Stratholme, 2 waiting')] }];
const part = this.state.part, item = (name, about, fare, on) => ({ name, about, fare, letter: name[0], bg: on ? 'rgba(199,163,77,.13)' : 'transparent', rim: on ? '#FFD25A' : '#A8895A', ink: on ? '#FFD25A' : '#fff' });
const areas = part === 'fare' ? fares : part === 'place' ? [{ place: 'Where you stand now', list: [item("Light's Hope", 'follows you by itself', money(this.state.cost), true)] }, { place: 'Fares you have set', list: [item('Everlook', 'gift: Conjured water', '1g 25s'), item("Un'Goro Crater", 'gift: Anti-Venom', '2g'), item('Everywhere else', '', '1g')] }] : part === 'gift' ? [{ place: "At Light's Hope", list: [item('Powerful Poultice', '12 in your bags', '', true)] }, { place: 'Drag another item from your bags here, or pick one you gave before', list: [item('Anti-Venom', '5 in your bags', ''), item('Conjured water', '40 in your bags', ''), item('No gift', '', '')] }] : [];
const slot = (key) => { const on = part === key; return { on, go: () => this.setState({ part: on ? '' : key }), bg: on ? '#3A2E14' : 'transparent', edge: on ? 'inset 0 0 0 2px #FFD25A' : 'none', dim: part && !on ? .45 : 1, rim: on ? '#FFD25A' : '#A8895A', ico: on ? '#FFE9B0' : '#FFD25A', cap: on ? '#FFD25A' : '#A89F8E' }; };
const all = (n) => () => this.setState({ many: Math.max(1, Math.min(20, this.state.many + n)) });
return { open: !!part, far: !part, areas, isPlace: part === 'place', isFare: part === 'fare', isGift: part === 'gift', heading: { fare: 'Your fare', place: 'Where you summon to', gift: 'Your gift' }[part] || '', notch: { place: '24px', fare: '213px', gift: '403px' }[part] || '0px', sPlace: slot('place'), sFare: slot('fare'), sGift: slot('gift'), shut: () => this.setState({ part: '' }), many: this.state.many, fewer: all(-1), extra: all(1), giftWord: this.state.many + (this.state.many > 1 ? ' Poultices' : ' Poultice'), fare: money(this.state.cost), cheaper: () => this.setState({ cost: Math.max(10, this.state.cost - 10) }), dearer: () => this.setState({ cost: this.state.cost + 10 }), title: s[0], sub: s[1], lit: s[2], turn: s[3], glow: s[4], mid: s[5], shards: n > 3 ? 13 : 14, riders, none: n < 2, count: n < 2 ? 'None yet' : '5',
empty: n ? 'Your advert went out 2 minutes ago.' : 'Set the place, the fare and a gift below, then click the orb.',
gold: n ? '21g' : '19g 50s', pauseWord: p ? 'Go on' : 'Pause', stopWord: 'Stop driving',
trading: n === 4 && !p && !part, accept: () => this.setState({ step: 1, sent: {} }), next: () => p ? this.setState({ paused: false }) : n === 4 ? null : this.setState({ step: n + 1, sent: {} }),
pause: () => this.setState({ paused: !p }), stop: () => this.setState({ step: 0, paused: false }) };
}'''
open('Main.dc.html','w').write(page('Warmo: Drive',main,mainjs.replace('NEAR',''),640,894))
open('Near.dc.html','w').write(page('Warmo: drivers near you',main,mainjs.replace('NEAR','fare'),640,894))
# shrunk
def dock(x,y,c,l,n,st): return f'<div style="position:absolute;left:{x}px;top:{y}px;display:flex;align-items:center;gap:10px">{slot(48,c,l,c)}<span style="text-shadow:0 1px 3px #000,0 0 5px #000"><span style="display:block;font-size:16px;font-weight:600;color:{c}">{n}</span><span style="display:block;font-size:14px;color:#ECE6DA">{st}</span></span></div>'
comp=f'''<div style="width:420px;height:340px;position:relative;background:#2b3029;font-family:Inter,system-ui,sans-serif;color:#ECE6DA">
<div style="position:absolute;left:40px;top:44px;width:170px;height:170px">{orb(170,'nothing',COUNT,'say')}</div>
{dock(196,34,'#D9AE82','H','Harlan','waiting, next')}{dock(222,105,'#5FD0F0','Y','Ysolde','landed, not paid')}{dock(196,176,'#FFF27A','B','Brannock','invited')}
<div style="position:absolute;left:0;top:228px;width:250px;text-align:center;text-shadow:0 1px 3px #000,0 0 6px #000"><h1 style="margin:0;font-family:Marcellus,serif;font-weight:400;font-size:25px;color:#FFD25A">Summon Harlan</h1></div>
<div style="position:absolute;left:50px;top:270px;width:150px;display:flex;justify-content:center;gap:12px">
<a href="Main.dc.html" aria-label="Open the window" style="{SLOT.format(s=44,c='#A8895A')};color:#FFD25A">{svg('<path d="M4 8V4h4M16 12v4h-4M4 4l5 5M16 16l-5-5"/>')}</a>
<button aria-label="Pause" style="{SLOT.format(s=44,c='#A8895A')};color:#FFD25A;padding:0">{svg('<path d="M7 5v10M13 5v10"/>')}</button>
</div>
</div>'''
open('Compact.dc.html','w').write(page('Warmo: shrunk',comp,'''renderVals() { return { lit: '.9', turn: '12s', glow: '0 0 28px 5px rgba(255,210,90,.6)', shards: 14, say: 'Summon Harlan', nothing: () => {} }; }''',420,340))
# ride
SEG='<span style="display:inline-flex;border:1px solid rgba(199,163,77,.5)"><sc-for list="{{%s}}" as="o" hint-placeholder-count="3"><button onClick="{{o.go}}" aria-pressed="{{o.on}}" style="height:38px;padding:0 14px;white-space:nowrap;border:0;border-left:1px solid rgba(199,163,77,.25);font-size:15px;color:{{o.ink}};background:{{o.bg}}">{{o.name}}</button></sc-for></span>'
PICK="const seg = (key, list) => list.map((name) => { const on = this.state[key] === name; return { name, on, ink: on ? '#FFD25A' : '#D9CFB8', bg: on ? 'rgba(255,210,0,.16)' : '#000', go: () => this.setState({ [key]: name }) }; });\nconst money = (c) => [c >= 100 ? Math.floor(c / 100) + 'g' : '', c % 100 ? c % 100 + 's' : ''].filter(Boolean).join(' ') || '0g';"
ride=f'''<div style="width:640px;height:894px;box-sizing:border-box;padding:70px 24px 0;position:relative;background:#2b3029;font-family:Inter,system-ui,sans-serif;font-size:18px;color:#ECE6DA">
<div style="{PANEL};height:800px;display:flex;flex-direction:column">
{head('Ride')}
<sc-if value="{{{{finding}}}}" hint-placeholder-val="{{{{true}}}}">
<div style="flex:1;min-height:0;padding:58px 20px 0;display:flex;flex-direction:column">
<div style="display:flex;gap:8px;align-items:center;height:52px;box-sizing:border-box;padding:0 8px 0 14px;background:#000;border:1px solid rgba(199,163,77,.7);border-radius:4px;color:#C9B27A">{svg('<circle cx="9" cy="9" r="5.5"/><path d="M13 13l4 4"/>')}
<input aria-label="Where to?" placeholder="Where to? Town, dungeon, zone or driver" value="{{{{q}}}}" onInput="{{{{type}}}}" style="flex:1;min-width:0;height:44px;padding:0;font-family:inherit;font-size:19px;color:#fff;background:none;border:0">
<sc-if value="{{{{busy}}}}" hint-placeholder-val="{{{{false}}}}"><button onClick="{{{{clear}}}}" aria-label="Clear" class="ic" style="width:36px">{X}</button></sc-if></div>
<sc-if value="{{{{browsing}}}}" hint-placeholder-val="{{{{true}}}}">
<div style="display:flex;align-items:center;gap:10px;padding:12px 0 4px">{SEG % 'modes'}<span style="flex:1"></span><sc-for list="{{{{recent}}}}" as="k" hint-placeholder-count="2"><button onClick="{{{{k.go}}}}" class="gb" style="height:36px;padding:0 12px;font-size:15px;color:#ECE6DA">{{{{k.name}}}}</button></sc-for></div>
</sc-if>
<sc-if value="{{{{all}}}}" hint-placeholder-val="{{{{false}}}}"><div style="display:flex;padding:8px 0 4px">{SEG % 'kinds'}</div></sc-if>
<sc-if value="{{{{picked}}}}" hint-placeholder-val="{{{{false}}}}">
<div style="display:flex;align-items:center;gap:8px;padding:12px 0 2px"><button onClick="{{{{clear}}}}" aria-label="Back to all places" class="ic">{svg('<path d="M12 4l-6 6 6 6"/>')}</button><div style="flex:1"><h1 style="margin:0;font-family:Marcellus,serif;font-weight:400;font-size:27px;line-height:32px;color:#FFD25A">{{{{title}}}}</h1><sc-if value="{{{{hasZone}}}}" hint-placeholder-val="{{{{true}}}}"><button onClick="{{{{goZone}}}}" style="padding:2px 0;border:0;background:none;font-size:15px;color:#B9B0A0;text-decoration:underline">{{{{zone}}}}</button></sc-if></div></div>
</sc-if>
<div style="flex:1;min-height:0;overflow:auto;margin:6px -8px 0 0;padding:0 8px 16px 0">
<sc-if value="{{{{nobody}}}}" hint-placeholder-val="{{{{false}}}}">
<div style="margin:8px 0 6px;padding:16px;border:1px solid rgba(199,163,77,.35);border-radius:4px;background:rgba(0,0,0,.4)">
<div style="font-weight:600;color:#fff">Nobody summons here right now</div>
<div style="display:flex;align-items:center;gap:12px;padding-top:14px"><span style="flex:1;font-size:16px;color:#B9B0A0">Tell me when somebody does</span><button onClick="{{{{watch}}}}" aria-pressed="{{{{watching}}}}" class="gb" style="width:150px;height:42px;font-size:16px;background:{{{{watchBg}}}}">{{{{watchWord}}}}</button></div>
<div style="display:flex;align-items:center;gap:8px;padding-top:10px"><span style="flex:1;font-size:16px;color:#B9B0A0">Ask drivers, and say what I'd pay</span><button onClick="{{{{payLess}}}}" aria-label="Offer less" class="gb" style="width:36px;height:42px;font-size:18px">&minus;</button><span style="width:62px;text-align:center;font-weight:600;color:#fff">{{{{pay}}}}</span><button onClick="{{{{payMore}}}}" aria-label="Offer more" class="gb" style="width:36px;height:42px;font-size:18px">+</button><button onClick="{{{{ask}}}}" class="gb" style="width:86px;height:42px;font-size:16px;font-weight:600;background:{{{{askBg}}}}">{{{{askWord}}}}</button></div>
</div>
</sc-if>
<sc-for list="{{{{sections}}}}" as="g" hint-placeholder-count="3">
<div>
<sc-if value="{{{{g.title}}}}" hint-placeholder-val="{{{{true}}}}"><button onClick="{{{{g.go}}}}" style="display:flex;width:100%;align-items:baseline;gap:10px;height:42px;padding:14px 4px 0 6px;box-sizing:border-box;border:0;background:none;text-align:left;box-shadow:inset 0 -1px 0 rgba(199,163,77,.3)"><span style="font-weight:600;font-size:17px;line-height:19px;color:#FFD25A">{{{{g.title}}}}</span><span style="font-size:14px;line-height:19px;color:#A89F8E">{{{{g.sub}}}}</span><span style="flex:1"></span><span style="font-size:14px;line-height:19px;color:#A89F8E">{{{{g.count}}}}</span></button></sc-if>
<sc-for list="{{{{g.drivers}}}}" as="d" hint-placeholder-count="2">
<div style="border-radius:4px;background:{{{{d.bg}}}}">
<div style="display:flex;align-items:center;gap:14px;height:62px;padding:0 0 0 6px">
<button onClick="{{{{d.flip}}}}" aria-expanded="{{{{d.open}}}}" aria-label="{{{{d.optWord}}}}" style="flex:1;min-width:0;height:62px;padding:0;display:flex;align-items:center;gap:14px;border:0;background:none;text-align:left;font-size:18px;color:#fff"><span style="{SLOT.format(s=42,c='{{d.rim}}')};font-size:17px;font-weight:700;color:{{{{d.rim}}}}">{{{{d.letter}}}}</span>
<span style="flex:1;min-width:0"><span style="display:block;white-space:nowrap;overflow:hidden;text-overflow:ellipsis"><span style="font-weight:600;color:#fff">{{{{d.title}}}}</span><span style="font-size:15px;color:#FFD25A">{{{{d.heart}}}}</span><span style="font-size:15px;color:#A89F8E">&nbsp; {{{{d.wait}}}}</span></span><span style="display:block;font-size:15px;color:#C9A2F2;white-space:nowrap;overflow:hidden;text-overflow:ellipsis">{{{{d.note}}}}</span></span></button>
<div style="font-weight:600;color:#FFE09A">{{{{d.fare}}}}</div>
<button onClick="{{{{d.book}}}}" class="gb" style="height:44px;width:82px;font-size:17px;font-weight:600">Book</button>
</div>
<sc-if value="{{{{d.open}}}}" hint-placeholder-val="{{{{false}}}}"><div style="padding:4px 0 14px 62px">
<div style="display:flex;align-items:center;gap:10px;padding-bottom:10px"><span style="font-size:15px;color:#A89F8E">Tip</span>{SEG % 'tips'}</div>
<div style="display:flex;gap:8px"><button onClick="{{{{d.like}}}}" class="gb" style="height:40px;padding:0 14px;font-size:15px">{{{{d.likeWord}}}}</button><button class="gb" style="height:40px;padding:0 14px;font-size:15px">Whisper</button><button onClick="{{{{d.block}}}}" class="gb" style="height:40px;padding:0 14px;font-size:15px">Block</button></div>
</div></sc-if>
</div>
</sc-for>
<sc-for list="{{{{g.places}}}}" as="p" hint-placeholder-count="3">
<button onClick="{{{{p.go}}}}" class="ck" style="display:flex;width:100%;box-sizing:border-box;align-items:center;gap:12px;height:46px;padding:0 6px;border:0;background:none;text-align:left;font-size:17px"><span style="font-weight:{{{{p.w}}}};color:{{{{p.ink}}}}">{{{{p.name}}}}</span><span style="font-size:15px;color:#A89F8E">{{{{p.about}}}}</span><span style="flex:1"></span><span style="font-size:15px;color:{{{{p.tone}}}}">{{{{p.now}}}}</span><span style="display:inline-flex;color:#A89F8E">{svg('<path d="M8 5l5 5-5 5"/>',16)}</span></button>
</sc-for>
</div>
</sc-for>
<sc-if value="{{{{none}}}}" hint-placeholder-val="{{{{false}}}}"><div style="padding:30px 16px;text-align:center;color:#B9B0A0">No place or driver by that name.</div></sc-if>
</div>
</div>
</sc-if>
<sc-if value="{{{{riding}}}}" hint-placeholder-val="{{{{false}}}}">
<div style="flex:1;display:flex;flex-direction:column;padding:106px 24px 20px;text-align:center">
<h1 style="margin:0;font-family:Marcellus,serif;font-weight:400;font-size:30px;line-height:38px;color:#FFD25A">{{{{big}}}}</h1>
<div style="font-size:16px;line-height:22px;color:#B9B0A0">{{{{small}}}}</div>
<div style="padding:12px 36px 14px">{DIV}</div>
<div style="font-size:22px;font-weight:600;color:#fff">{{{{ride.place}}}}, {{{{ride.fare}}}}</div>
<div style="padding-top:6px;color:#B9B0A0">{{{{ride.title}}}}</div><div style="padding-top:4px;font-size:16px;color:#C9A2F2">{{{{ride.note}}}}</div>
<div style="display:flex;justify-content:space-between;padding:40px 20px 0">
<sc-for list="{{{{steps}}}}" as="s" hint-placeholder-count="4">
<div style="display:flex;flex-direction:column;align-items:center;gap:10px;width:100px;font-size:15px;color:{{{{s.ink}}}}"><span style="{SLOT.format(s=44,c='{{s.rim}}')};font-size:17px;font-weight:700">{{{{s.num}}}}</span>{{{{s.name}}}}</div>
</sc-for>
</div>
<div style="flex:1"></div>
<sc-if value="{{{{underway}}}}" hint-placeholder-val="{{{{true}}}}"><button onClick="{{{{cancel}}}}" class="gb" style="height:44px;font-size:17px">Cancel ride</button></sc-if>
<sc-if value="{{{{arrived}}}}" hint-placeholder-val="{{{{false}}}}"><div style="display:flex;flex-direction:column;gap:10px"><button onClick="{{{{like}}}}" class="gb" style="height:48px;font-size:17px">{{{{likeWord}}}}</button><div style="display:flex;gap:10px"><button onClick="{{{{blockRide}}}}" class="gb" style="flex:1;height:48px;font-size:17px">Block driver</button><button onClick="{{{{cancel}}}}" class="gb" style="flex:1;height:48px;font-size:17px;font-weight:600;background:rgba(255,210,0,.18)">Done</button></div></div></sc-if>
</div>
</sc-if>
</div>
<div style="position:absolute;left:{{{{ox}}}};top:12px;transform:scale({{{{os}}}});transform-origin:0 0;width:200px;height:200px">{orb(200,'forward','','big')}</div>
</div>'''
ridejs='''state = { q: '', ride: null, step: 0, mode: 'MODE', more: 'MORE', tip: 'None', fav: { "Shuklock's Summons": true }, blocked: {}, done: false, kind: 'All', place: '', zone: '', watch: {}, asked: {}, pay: 150 };
renderVals() {
const st = this.state;
'''+PICK+'''
const PLACES = [["Undercity", "Tirisfal Glades", "city", "E"], ["Orgrimmar", "Durotar", "city", "K"], ["Thunder Bluff", "Mulgore", "city", "K"], ["Ratchet", "The Barrens", "town", "K"], ["Crossroads", "The Barrens", "town", "K"], ["Gadgetzan", "Tanaris", "town", "K"], ["Everlook", "Winterspring", "town", "K"], ["Cenarion Hold", "Silithus", "town", "K"], ["Camp Mojache", "Feralas", "town", "K"], ["Brackenwall Village", "Dustwallow Marsh", "town", "K"], ["Splintertree Post", "Ashenvale", "town", "K"], ["Sun Rock Retreat", "Stonetalon Mountains", "town", "K"], ["Shadowprey Village", "Desolace", "town", "K"], ["Freewind Post", "Thousand Needles", "town", "K"], ["Marshal's Refuge", "Un'Goro Crater", "town", "K"], ["Nighthaven", "Moonglade", "town", "K"], ["Valormok", "Azshara", "town", "K"], ["Booty Bay", "Stranglethorn Vale", "town", "E"], ["Grom'gol", "Stranglethorn Vale", "town", "E"], ["Tarren Mill", "Hillsbrad Foothills", "town", "E"], ["Light's Hope Chapel", "Eastern Plaguelands", "town", "E"], ["Kargath", "Badlands", "town", "E"], ["Stonard", "Swamp of Sorrows", "town", "E"], ["Hammerfall", "Arathi Highlands", "town", "E"], ["Revantusk Village", "The Hinterlands", "town", "E"], ["Thorium Point", "Searing Gorge", "town", "E"], ["Blackrock Mountain", "Burning Steppes", "dungeon", "E"], ["Zul'Farrak", "Tanaris", "dungeon", "K"], ["Dire Maul", "Feralas", "dungeon", "K"], ["Maraudon", "Desolace", "dungeon", "K"], ["Scarlet Monastery", "Tirisfal Glades", "dungeon", "E"], ["Razorfen Kraul", "The Barrens", "dungeon", "K"], ["Razorfen Downs", "The Barrens", "dungeon", "K"], ["Wailing Caverns", "The Barrens", "dungeon", "K"], ["Stratholme", "Eastern Plaguelands", "dungeon", "E"], ["Scholomance", "Western Plaguelands", "dungeon", "E"], ["Uldaman", "Badlands", "dungeon", "E"], ["Sunken Temple", "Swamp of Sorrows", "dungeon", "E"], ["Shadowfang Keep", "Silverpine Forest", "dungeon", "E"], ["Gnomeregan", "Dun Morogh", "dungeon", "E"], ["Blackfathom Deeps", "Ashenvale", "dungeon", "K"], ["Zul'Gurub", "Stranglethorn Vale", "dungeon", "E"], ["Onyxia's Lair", "Dustwallow Marsh", "dungeon", "K"], ["Ahn'Qiraj", "Silithus", "dungeon", "K"]].map((p) => ({ name: p[0], zone: p[1], kind: p[2], land: p[3] }));
const L = [
["Light's Hope Chapel", "Shuklock's Summons", 100, 'Fast - Gift: Powerful Poultice', 0], ["Light's Hope Chapel", 'Harlan', 150, '', 0], ["Light's Hope Chapel", 'Grim Rides', 150, 'Two warlocks, no waiting', 1],
['Blackrock Mountain', 'Ashwen', 125, 'Gift: Free water', 0], ['Blackrock Mountain', 'Dorrit', 150, '', 2],
['Everlook', 'Maribeth', 125, 'Gift: Conjured water', 1],
["Marshal's Refuge", 'Corvane', 200, 'Gift: Anti-Venom', 0], ["Marshal's Refuge", 'Pell', 250, '', 2],
['Stratholme', 'Velka', 200, 'At the service gate', 0], ["Zul'Farrak", 'Tobin', 80, '', 0]
].filter((r) => !st.blocked[r[1]]).map((r) => ({ place: r[0], title: r[1], letter: r[1][0], cost: r[2], fare: money(r[2]), note: r[3], wait: r[4] ? r[4] + ' ahead of you' : 'no wait' }));
const extra = { None: 0, '10s': 10, '25s': 25, '50s': 50 }[st.tip];
const book = (d) => { const fav = !!st.fav[d.title], open = st.more === d.title; return { ...d, open, bg: open ? 'rgba(199,163,77,.1)' : 'transparent', rim: fav ? '#FFD25A' : '#A9AAF7', heart: fav ? '\u00A0 \u2665' : '', optWord: 'Options for ' + d.title, flip: () => this.setState({ more: open ? '' : d.title }), like: () => this.setState({ fav: { ...st.fav, [d.title]: !fav } }), likeWord: fav ? 'Remove favorite' : 'Favorite', block: () => this.setState({ more: '', blocked: { ...st.blocked, [d.title]: true } }), book: () => this.setState({ ride: { ...d, fare: money(d.cost + extra) + (extra ? ' with tip' : '') }, step: 0, more: '' }) }; };
const at = (name) => L.filter((d) => d.place === name).sort((a, b) => (st.fav[b.title] ? 1 : 0) - (st.fav[a.title] ? 1 : 0) || a.cost - b.cost).map(book);
const toPlace = (p) => () => this.setState({ place: p.name, zone: '', q: '' }), toZone = (z) => () => this.setState({ zone: z, place: '', q: '' });
const placeRow = (p, zoned) => { const d = at(p.name), n = d.length; return { name: p.name, about: zoned ? p.zone : p.kind === 'dungeon' ? 'dungeon' : p.kind === 'city' ? 'city' : '', w: n ? 600 : 400, ink: n ? '#fff' : '#C9C0AE', now: n ? n + (n === 1 ? ' warlock, ' : ' warlocks, from ') + d[0].fare : 'nobody now', tone: n ? '#FFE09A' : '#A89F8E', go: toPlace(p) }; };
const full = (p) => { const d = at(p.name); return { title: p.name, sub: p.zone, count: d.length === 1 ? '1 warlock' : d.length + ' warlocks', go: toPlace(p), drivers: d, places: [] }; };
const q = st.q.trim().toLowerCase(), here = PLACES.find((p) => p.name === st.place), open = PLACES.filter((p) => at(p.name).length).sort((a, b) => at(b.name).length - at(a.name).length || a.name.localeCompare(b.name));
let sections = [], nobody = false;
if (q) {
const hit = PLACES.filter((p) => (p.name + ' ' + p.zone).toLowerCase().includes(q)), men = L.filter((d) => d.title.toLowerCase().includes(q)).map(book);
hit.sort((a, b) => at(b.name).length - at(a.name).length);
if (hit.length) sections.push({ title: 'Places', sub: '', count: '', go: () => {}, drivers: [], places: hit.map((p) => placeRow(p, true)) });
if (men.length) sections.push({ title: 'Drivers', sub: '', count: '', go: () => {}, places: [], drivers: men.map((d) => ({ ...d, note: d.place })) });
} else if (here) {
const d = at(here.name), rest = PLACES.filter((p) => p.zone === here.zone && p !== here); nobody = !d.length;
if (d.length) sections.push({ title: '', drivers: d, places: [] });
if (rest.length) sections.push({ title: 'Also in ' + here.zone, sub: '', count: '', go: toZone(here.zone), drivers: [], places: rest.map((p) => placeRow(p)) });
} else if (st.zone) {
const z = PLACES.filter((p) => p.zone === st.zone), quiet = z.filter((p) => !at(p.name).length);
sections = z.filter((p) => at(p.name).length).map((p) => ({ ...full(p), sub: '' }));
if (quiet.length) sections.push({ title: 'Nobody there now', sub: '', count: '', go: () => {}, drivers: [], places: quiet.map((p) => placeRow(p)) });
} else if (st.mode === 'Open now') sections = open.map(full);
else {
const pool = PLACES.filter((p) => st.kind === 'All' || (st.kind === 'Dungeons' ? p.kind === 'dungeon' : p.land === (st.kind === 'Kalimdor' ? 'K' : 'E')));
sections = [...new Set(pool.map((p) => p.zone))].sort().map((z) => ({ title: z, sub: '', count: '', go: toZone(z), drivers: [], places: pool.filter((p) => p.zone === z).map((p) => placeRow(p)) }));
}
const on = !!st.ride, n = st.step, r = st.ride || book(L[0]), browsing = !q && !here && !st.zone, asked = !!st.asked[st.place], watching = !!st.watch[st.place];
const none = '0 0 0 rgba(0,0,0,0)', gold = '0 0 34px 6px rgba(255,210,90,.6)';
const S = on ? [['Asking the driver', 'usually a few seconds', '.4', '30s', none], ["You're in the group", 'your summon is next, stay where you are', '.65', '20s', none], ['Accept the summon', 'to ' + r.place, '1', '4s', '0 0 44px 12px rgba(168,92,240,.8)'], ['Pay ' + r.fare, 'opens the trade, you type the gold', '.3', '30s', gold], ["You're there", 'paid, thanked, and out of the group', '.5', '30s', none]][n] : ['Pick a driver', '', '.75', '30s', none];
const arrived = on && n === 4, liked = on && !!st.fav[r.title];
const steps = ['Asked', 'In group', 'Summon', 'Pay'].map((name, i) => ({ name, num: i + 1, rim: i <= n ? '#FFD25A' : '#5A5348', ink: i <= n ? '#FFD25A' : '#A89F8E' }));
return { tips: seg('tip', ['None', '10s', '25s', '50s']), arrived, underway: on && !arrived, likeWord: liked ? 'In my favorites' : 'Add to favorites', like: () => this.setState({ fav: { ...st.fav, [r.title]: !liked } }), blockRide: () => this.setState({ blocked: { ...st.blocked, [r.title]: true }, ride: null, step: 0 }), q: st.q, type: (e) => this.setState({ q: e.target.value }), clear: () => this.setState({ q: '', place: '', zone: '' }), busy: !browsing, browsing, all: browsing && st.mode === 'All places', picked: !q && !browsing, title: st.place || st.zone, hasZone: !!here, zone: here ? here.zone : '', goZone: here ? toZone(here.zone) : () => {}, modes: seg('mode', ['Open now', 'All places']), kinds: seg('kind', ['All', 'Kalimdor', 'Eastern Kingdoms', 'Dungeons']),
recent: ["Light's Hope Chapel", 'Orgrimmar'].map((name) => ({ name: name.replace(' Chapel', ''), go: toPlace({ name }) })), sections, nobody, none: q && !sections.length, finding: !on, riding: on, ride: r, steps,
watching, watch: () => this.setState({ watch: { ...st.watch, [st.place]: !watching } }), watchWord: watching ? 'Will tell you' : 'Tell me', watchBg: watching ? 'rgba(255,210,0,.16)' : 'rgba(0,0,0,.55)', ask: () => this.setState({ asked: { ...st.asked, [st.place]: !asked } }), askWord: asked ? 'Asked' : 'Ask', askBg: asked ? 'rgba(255,210,0,.16)' : 'rgba(0,0,0,.55)', pay: money(st.pay), payLess: () => this.setState({ pay: Math.max(10, st.pay - 10) }), payMore: () => this.setState({ pay: st.pay + 10 }),
ox: on ? '220px' : '255px', os: on ? 1 : .65, big: S[0], small: S[1], lit: S[2], turn: S[3], glow: S[4],
forward: () => { if (on) this.setState(n === 4 ? { ride: null, step: 0 } : { step: n + 1 }); }, cancel: () => this.setState({ ride: null, step: 0 }) };
}'''
open('Ride.dc.html','w').write(page('Warmo: Ride',ride,ridejs.replace('MODE','Open now').replace('MORE','Harlan'),640,894))
open('Places.dc.html','w').write(page('Warmo: Ride, all places',ride,ridejs.replace('MODE','All places').replace('MORE',''),640,894))
# settings
setcss='''.row{display:flex;align-items:center;gap:12px;min-height:38px;font-size:16px;color:#ECE6DA;width:100%;text-align:left}
.ck{background:none;border:0;padding:0 4px;margin:0 -4px}.ck:hover{background:rgba(199,163,77,.07)}
input[type=range]{accent-color:#C7A34D;width:190px}
'''
st=f'''<div style="width:1080px;height:800px;box-sizing:border-box;padding:24px;background:#2b3029;font-family:Inter,system-ui,sans-serif;font-size:16px;color:#ECE6DA">
<div style="{PANEL};height:752px;box-sizing:border-box;display:flex;flex-direction:column">
<div style="display:flex;align-items:center;gap:12px;height:58px;padding:0 10px 0 16px;box-shadow:inset 0 -1px 0 rgba(199,163,77,.35);flex:none">
<span style="position:relative;width:38px;height:38px"><img src="{S}" alt="" style="position:absolute;left:0;top:0;width:38px"><img src="{P}" alt="" style="position:absolute;left:4px;top:4px;width:30px"><img src="{R}" alt="" style="position:absolute;left:0;top:0;width:38px"></span>
<h1 style="margin:0;font-family:Marcellus,serif;font-weight:400;font-size:22px;color:#FFD25A">Warmo settings</h1>
<div style="flex:1"></div>
<input aria-label="Find a setting" placeholder="Find a setting" value="{{{{q}}}}" onInput="{{{{find}}}}" style="width:230px;height:34px;box-sizing:border-box;padding:0 12px;font-family:inherit;font-size:15px;color:#fff;background:#000;border:1px solid rgba(199,163,77,.55);border-radius:3px">
<a href="Main.dc.html" aria-label="Close settings" class="ic">{X}</a>
</div>
<div style="flex:1;display:flex;min-height:0">
<nav style="width:216px;flex:none;box-sizing:border-box;padding:14px 10px 12px 14px;display:flex;flex-direction:column;border-right:1px solid rgba(199,163,77,.2)">
<sc-for list="{{{{nav}}}}" as="g" hint-placeholder-count="3">
<div style="padding-bottom:12px">
<div style="font-size:13px;letter-spacing:1px;color:#A89F8E;padding:4px 2px 6px">{{{{g.name}}}}</div>
<sc-for list="{{{{g.pages}}}}" as="p" hint-placeholder-count="4">
<button onClick="{{{{p.go}}}}" style="display:block;width:100%;height:36px;padding:0 10px 0 14px;text-align:left;font-size:16px;border:0;color:{{{{p.ink}}}};background:{{{{p.bg}}}};box-shadow:{{{{p.bar}}}}">{{{{p.name}}}}</button>
</sc-for>
</div>
</sc-for>
<div style="flex:1"></div>
<div style="border-top:1px solid rgba(199,163,77,.2);padding-top:8px">
<button style="display:block;width:100%;height:36px;padding:0 14px;text-align:left;font-size:16px;border:0;background:none;color:#A89F8E">Key bindings</button>
</div>
</nav>
<main style="flex:1;min-width:0;box-sizing:border-box;padding:18px 24px;overflow:auto;display:flex;flex-direction:column;gap:14px">
<div style="display:flex;align-items:baseline;gap:14px"><h2 style="margin:0;font-family:Marcellus,serif;font-weight:400;font-size:26px;color:#FFD25A">{{{{title}}}}</h2><span style="color:#B9B0A0">{{{{desc}}}}</span></div>
<sc-for list="{{{{cards}}}}" as="c" hint-placeholder-count="2">
<section style="flex:none;border:1px solid rgba(199,163,77,.35);border-radius:4px;background:rgba(0,0,0,.4);padding:10px 16px 12px">
<sc-if value="{{{{c.fold}}}}" hint-placeholder-val="{{{{false}}}}"><button onClick="{{{{c.flip}}}}" class="row ck" style="color:#E6C46A"><span>{{{{c.arrow}}}}</span><span>{{{{c.name}}}}</span><span style="color:#A89F8E;font-size:15px">{{{{c.sum}}}}</span></button></sc-if>
<sc-if value="{{{{c.plain}}}}" hint-placeholder-val="{{{{true}}}}"><h3 style="margin:0;padding:2px 0 4px;font-size:16px;font-weight:600;color:#E6C46A">{{{{c.name}}}}</h3></sc-if>
<sc-if value="{{{{c.me}}}}" hint-placeholder-val="{{{{false}}}}">
<div style="max-width:560px;padding:4px 0 6px">
<div style="height:30px;display:flex;align-items:center;font-weight:600;font-size:17px;color:#FFD25A;box-shadow:inset 0 -1px 0 rgba(199,163,77,.3)">Light's Hope</div>
<div style="display:flex;align-items:center;gap:14px;height:64px">
<span style="{SLOT.format(s=42,c='#8F90F0')};font-size:17px;font-weight:700;color:#A9AAF7">{{{{me.letter}}}}</span>
<div style="flex:1;min-width:0"><div style="font-weight:600;font-size:18px;color:#fff">{{{{me.name}}}}<span style="font-weight:400;font-size:15px;color:#A89F8E">&nbsp; no wait</span></div><div style="font-size:15px;color:#C9A2F2">{{{{me.note}}}}</div></div>
<div style="font-weight:600;font-size:18px;color:#FFE09A">1g 50s</div>
<span style="width:82px;height:40px;box-sizing:border-box;border:1px solid rgba(199,163,77,.35);border-radius:3px;color:#A89F8E;display:flex;align-items:center;justify-content:center">Book</span>
</div>
<div style="font-size:15px;line-height:1.45;color:#B9B0A0">{{{{me.why}}}}</div>
</div>
</sc-if>
<sc-if value="{{{{c.table}}}}" hint-placeholder-val="{{{{false}}}}">
<div>
<div class="row" style="color:#A89F8E;font-size:14px;min-height:28px"><span style="width:170px">Place</span><span style="width:100px">Fare</span><span style="flex:1">Gift</span><span style="width:122px;text-align:center">Each rider gets</span></div>
<sc-for list="{{{{places}}}}" as="p" hint-placeholder-count="4">
<div class="row" style="min-height:58px;border-top:1px solid rgba(199,163,77,.15)">
<span style="width:170px;font-weight:600;color:#fff">{{{{p.place}}}}</span>
<button class="gb" style="width:88px;height:36px;margin-right:12px;font-size:16px;color:#fff">{{{{p.fare}}}}</button>
<span style="flex:1;display:flex;align-items:center;gap:10px;min-width:0"><span style="{SLOT.format(s=40,c='#A8895A')};color:{{{{p.tint}}}}">{svg('<path d="M3 8h14v3H3zM4.5 11v6h11v-6M10 8v9M10 8C8 3 4 5 6 8M10 8c2-5 6-3 4 0"/>')}</span><span style="color:{{{{p.tint}}}}">{{{{p.gift}}}}</span></span>
<span style="width:122px;display:flex;align-items:center;justify-content:space-between"><sc-if value="{{{{p.has}}}}" hint-placeholder-val="{{{{true}}}}"><button onClick="{{{{p.less}}}}" aria-label="Fewer" class="gb" style="width:36px;height:36px;font-size:18px">&minus;</button><span style="font-weight:600;color:#fff">{{{{p.n}}}}</span><button onClick="{{{{p.more}}}}" aria-label="More" class="gb" style="width:36px;height:36px;font-size:18px">+</button></sc-if></span>
</div>
</sc-for>
</div>
</sc-if>
<sc-for list="{{{{c.msgs}}}}" as="m" hint-placeholder-count="5">
<div style="border-top:1px solid rgba(199,163,77,.15)">
<button onClick="{{{{m.flip}}}}" aria-expanded="{{{{m.open}}}}" class="row ck" style="min-height:58px">
<span style="flex:1;min-width:0"><span style="display:flex;align-items:baseline;gap:10px"><span style="font-weight:600;color:#fff">{{{{m.name}}}}</span><span style="font-size:14px;color:#A89F8E">{{{{m.when}}}}</span></span>
<span style="display:block;font-size:15px;color:#B9B0A0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;padding-top:3px">{{{{m.shown}}}}</span></span>
<span style="font-size:14px;color:#FFD25A;flex:none">{{{{m.tag}}}}</span><span style="color:#E6C46A;flex:none">{{{{m.arrow}}}}</span></button>
<sc-if value="{{{{m.open}}}}" hint-placeholder-val="{{{{false}}}}">
<div style="padding:4px 0 14px;display:flex;flex-direction:column;gap:10px">
<textarea aria-label="{{{{m.name}}}}" value="{{{{m.text}}}}" onInput="{{{{m.type}}}}" rows="3" style="box-sizing:border-box;width:100%;padding:10px 12px;font-family:inherit;font-size:16px;line-height:1.45;color:#fff;background:#000;border:1px solid rgba(199,163,77,.55);border-radius:3px;resize:none"></textarea>
<div style="display:flex;flex-wrap:wrap;align-items:center;gap:8px"><span style="font-size:14px;color:#A89F8E">Put in</span><sc-for list="{{{{m.chips}}}}" as="k" hint-placeholder-count="4"><button onClick="{{{{k.add}}}}" class="gb" style="height:34px;padding:0 12px;font-size:15px">{{{{k.name}}}}</button></sc-for><span style="flex:1"></span><span style="font-size:14px;color:{{{{m.lenInk}}}}">{{{{m.len}}}}</span></div>
<div style="font-size:15px;line-height:1.45;color:#E79BF0"><span style="color:#A89F8E">They read: </span>{{{{m.shown}}}}</div>
<div style="display:flex;align-items:center;gap:8px"><sc-if value="{{{{m.can}}}}" hint-placeholder-val="{{{{false}}}}"><button onClick="{{{{m.auto}}}}" aria-pressed="{{{{m.self}}}}" class="row ck" style="width:auto"><span style="width:20px;height:20px;box-sizing:border-box;border:1px solid rgba(199,163,77,.75);background:#000;color:#FFD25A;display:inline-flex;align-items:center;justify-content:center;flex:none"><sc-if value="{{{{m.self}}}}" hint-placeholder-val="{{{{false}}}}">{svg('<path d="M4 10l4 5 8-11"/>',18)}</sc-if></span><span>{{{{m.canWords}}}}</span></button></sc-if><span style="flex:1"></span><button onClick="{{{{m.reset}}}}" class="gb" style="height:36px;padding:0 14px;font-size:15px">Reset this one</button></div>
</div>
</sc-if>
</div>
</sc-for>
<sc-for list="{{{{c.rows}}}}" as="r" hint-placeholder-count="4">
<div>
<sc-if value="{{{{r.check}}}}" hint-placeholder-val="{{{{true}}}}"><button onClick="{{{{r.flip}}}}" aria-pressed="{{{{r.on}}}}" class="row ck"><span style="width:20px;height:20px;box-sizing:border-box;border:1px solid rgba(199,163,77,.75);background:#000;color:#FFD25A;display:inline-flex;align-items:center;justify-content:center;flex:none"><sc-if value="{{{{r.on}}}}" hint-placeholder-val="{{{{true}}}}">{svg('<path d="M4 10l4 5 8-11"/>',18)}</sc-if></span><span>{{{{r.name}}}}</span></button></sc-if>
<sc-if value="{{{{r.slide}}}}" hint-placeholder-val="{{{{false}}}}"><div class="row"><span style="flex:1">{{{{r.name}}}}</span><input type="range" aria-label="{{{{r.name}}}}" min="{{{{r.min}}}}" max="{{{{r.max}}}}" value="{{{{r.v}}}}" onInput="{{{{r.set}}}}"><span style="width:84px;text-align:right;color:#FFD25A">{{{{r.text}}}}</span></div></sc-if>
<sc-if value="{{{{r.pick}}}}" hint-placeholder-val="{{{{false}}}}"><div class="row"><span style="flex:1">{{{{r.name}}}}</span><span style="display:inline-flex;border:1px solid rgba(199,163,77,.5)"><sc-for list="{{{{r.opts}}}}" as="o" hint-placeholder-count="3"><button onClick="{{{{o.go}}}}" aria-pressed="{{{{o.on}}}}" style="height:34px;padding:0 14px;border:0;border-left:1px solid rgba(199,163,77,.25);font-size:15px;color:{{{{o.ink}}}};background:{{{{o.bg}}}}">{{{{o.name}}}}</button></sc-for></span></div></sc-if>
<sc-if value="{{{{r.write}}}}" hint-placeholder-val="{{{{false}}}}"><div class="row" style="min-height:48px"><span style="width:170px">{{{{r.name}}}}</span><input aria-label="{{{{r.name}}}}" value="{{{{r.v}}}}" maxlength="{{{{r.max}}}}" onInput="{{{{r.type}}}}" style="flex:1;height:36px;box-sizing:border-box;padding:0 12px;font-family:inherit;font-size:16px;color:#fff;background:#000;border:1px solid rgba(199,163,77,.55);border-radius:3px"><span style="width:76px;text-align:right;font-size:14px;color:#A89F8E">{{{{r.len}}}}</span></div></sc-if>
<sc-if value="{{{{r.press}}}}" hint-placeholder-val="{{{{false}}}}"><div class="row"><span style="flex:1">{{{{r.name}}}}</span><button class="gb" style="height:34px;padding:0 16px;font-size:15px">{{{{r.text}}}}</button></div></sc-if>
</div>
</sc-for>
</section>
</sc-for>
<sc-if value="{{{{lost}}}}" hint-placeholder-val="{{{{false}}}}"><div style="color:#B9B0A0">No setting has that in its name.</div></sc-if>
</main>
</div>
</div>
</div>'''
stjs='''state = { page: 0, q: '', set: {}, open: {}, msg: '', txt: {}, self: {}, many: [1, 1, 3, 1] };
pages() {
const c = (name, on) => ({ k: 'c', name, d: !!on }), s = (name, d, min, max, unit) => ({ k: 's', name, d, min, max, unit }), p = (name, d, ...o) => ({ k: 'p', name, d, o }), b = (name, text) => ({ k: 'b', name, text }), t = (name, d, max) => ({ k: 't', name, d, max });
return [
['DRIVING', 'How you appear', 'Your line in the driver list, for everybody on the network.', [['Riders see this', 'me', []], ['Your line', '', [t('Name riders see', "Shuklock's Summons", 24), t('Your note', 'Fast', 32), c('Say the gift in my note', 1)]]]],
['DRIVING', 'Places and gifts', 'What each place costs, and what riders get.', [['Your places', 'table', []], ['Prices', '', [c('Skip requests that offer less than my price', 1), s('Regulars get off', 10, 0, 50, '%')]]]],
['DRIVING', 'Getting riders', 'Who gets in, and how they hear about you.', [['Inviting', '', [c('Invite riders who whisper me', 1), c('Invite public chat riders', 0), p('Group size', 'Auto', 'Auto', '5', '10')]], ['Chat adverts', '', [b('Advertise in these channels', 'Trade, LFG'), s('Remind me to advertise every', 5, 0, 30, ' min')]], ['Alerts', '', [c('Tell me when riders are waiting', 1)]], ['More', 'request words, public replies, busy whisper', [c('Whisper back to public requests', 0), c('Whisper to riders already in a group', 0), b('Request words', 'Edit')]]]],
['DRIVING', 'Messages', 'Click one to change it. It saves as you type.', [['On the rider buttons', 'msgs:b', []], ['Other whispers to riders', 'msgs:w', []], ['Chat and group', 'msgs:g', []], ['All messages', '', [c('Write to other players in English', 0), b('Put every message back', 'Reset all')]]]],
['DRIVING', 'Summoning', 'The orb and what it does for you.', [['The orb', '', [b('See how driving works again', 'Show me'), b('Key for the orb', 'Set a key'), s('Orb size', 100, 50, 200, '%')]], ['While you summon', '', [c('Only cast with a Soul Shard', 1), c('Ask the raid to click the portal', 1), c('Call out summons in group chat', 0), s('Warn me at this many shards', 5, 0, 20, '')]], ['Pausing', '', [c('Pause when I am away, in an instance or on a flight', 1), c('Pause when a rider has waited 4 minutes', 1)]]]],
['DRIVING', 'Getting paid', 'The trade, thanks and riders who leave.', [['The trade', '', [c('Open the trade for a rider who landed', 1), c('Remind riders who have not paid', 1), c('Remove riders after the thanks', 1)]], ['Riders who leave without paying', '', [p('What to do', 'Remember', 'Nothing', 'Remember', 'Block')]], ['More', 'smaller payments, mail, guild rides', [c('Count a smaller payment as paid', 0), c('Whisper about paying by mail', 0), c('Guild rides on the house', 0)]]]],
['RIDING', 'Booking', 'What you see on Ride, and what happens by itself.', [['The driver list', '', [p('Cheapest or quickest first', 'Cheapest', 'Cheapest', 'Quickest'), s('Hide fares above', 5, 1, 20, 'g'), c('Show my favorite drivers first', 1), c('Show drivers whose group is full', 0)]], ['Once I have booked', '', [c("Accept my driver's group invite", 1), c('Leave the group after I pay', 1), p('Tip', 'None', 'None', '10s', '25s', '50s')]], ['Thank my driver', '', [t('Whisper after I pay', 'Thanks for the summon!', 120)]]]],
['RIDING', 'Tell me when', 'Pop-ups and sounds while you do something else.', [['My ride', '', [c('My driver invites me', 1), c('The summon is ready to accept', 1), c('Play a sound as well', 1)]], ['Places I wait for', '', [b("Zul'Gurub", 'Stop waiting'), b('Stonard', 'Stop waiting'), s('Only below', 3, 1, 20, 'g')]], ['Favorite drivers', '', [c('A favorite comes online', 1)]]]],
['RIDING', 'My drivers', 'Favorites, and drivers you never want again.', [['Favorites', '', [b("Shuklock's Summons", 'Remove'), b('Maribeth', 'Remove')]], ['Blocked drivers', '', [b('Grimtooth', 'Unblock')]]]],
['WARMO', 'Look', 'The same choices as your kits.', [['Window', '', [s('Size', 100, 60, 160, '%'), c('Minimap button', 1), c('Sounds', 1)]]]],
['WARMO', 'Crew', 'Who is in it, and the split, are on the Crew tab.', [['Your crew', '', [c("Accept my crew's invites", 1), c('Take turns', 0), c('Open with my crew on call', 0), c('Keep driving with clickers offline', 0)]]]],
['WARMO', 'Blocked riders', 'They cannot book you.', [['Blocked', '', [b('Nobody is blocked', 'Add a name')]]]]
];
}
messages() {
return [
['b', 'Nudge', "when they haven't accepted your invite", 'Nudge button', "Hi {name}, your invite to {dest} is still open. Accept it and I'll bring you right over!"],
['b', "You're next", 'when they are first in line', 'Next button', "You're next, {name}. I'll invite you as soon as there is room.", 'Send it by itself when they reach the front'],
['b', 'Greeting', 'when you start their summon', 'Greet button', '{service}: summoning you to {dest} now - please accept the summon! The ride is {price}; just open trade with any of us when you land.', 'Send it by itself when you start their summon'],
['b', 'Welcome, please pay', 'when they land', 'Remind button', 'Welcome to {dest}, {name}! Your ride was {price} - please open trade with any of us. Thank you!', 'Send it by itself 25 seconds after they land, once'],
['b', 'Thanks', 'when they have paid', 'Thank button', 'Thank you, {name}! Enjoy {dest} - {service} is here whenever you need a lift.'],
['w', 'Price', 'when someone asks what it costs', '', '{service}: a summon to {dest} is {price}. Whisper me "{keyword}" and your invite is on its way.'],
['w', 'Offer', 'to a buyer in public chat, with the invite', '', "{service}: saw you need a summon to {dest} - it's {price}. Accept the invite and we'll bring you right over!"],
['w', 'Where to?', "when the place isn't known", '', '{service}: we summon to {places}. Where would you like to go? Whisper me the place.'],
['w', 'Already in a group', "when they can't be invited", '', '{service}: you are already in a group - leave it and whisper me "{keyword}" again for your invite.'],
['w', 'Thanks for the tip', 'when they pay more than your price', '', 'Thank you for the tip, {name}! Enjoy {dest} - {service} is here whenever you need a lift.'],
['w', 'Paid too little', 'when the trade is short', '', 'Thanks {name}! That was {paid} of {price} - could you trade the remaining {due}? Much appreciated.'],
['w', 'Oops, wrong invite', 'when you undo a wrong invite', '', 'Sorry {name}, that invite was my mistake. Have a good one!'],
['w', 'Blocked', 'to a blocked player who asks', '', "Sorry {name}, {service} won't be summoning you: {reason}."],
['w', 'Get the addon', 'to a rider without it, when you pick it', '', 'Thanks for riding with me! You can also book me with the Warmo addon.'],
['g', 'My advert', 'public chat, when you advertise', '', '{service} - instant summons to {dest} for {price}! Whisper me "{keyword}" for an invite.'],
['g', 'Ask a summoner', 'group chat, to a Warlock without the addon', '', '{summoner}: please summon {name}'],
['g', 'Raid summon', 'to a raider, when their summon starts', '', 'Summon coming from {caster} - accept it when it pops'],
['g', 'Click the portal', 'raid chat, when you need clickers', '', 'Summoning {name} - click the portal please']
].map((m) => ({ at: m[0], name: m[1], when: m[2], tag: m[3], base: m[4], can: m[5] }));
}
renderVals() {
const st = this.state, all = this.pages(), q = st.q.trim().toLowerCase(), seek = q.length > 1;
const put = (k, v) => this.setState({ set: { ...st.set, [k]: v } });
const row = (r) => { const v = st.set[r.name] ?? r.d; return { name: r.name, text: r.k === 's' ? v + r.unit : r.text, check: r.k === 'c', slide: r.k === 's', pick: r.k === 'p', press: r.k === 'b', write: r.k === 't', len: r.k === 't' ? String(v).length + ' of ' + r.max : '', type: (e) => put(r.name, e.target.value), on: r.k === 'c' && v, flip: () => put(r.name, !v), v, min: r.min, max: r.max, set: (e) => put(r.name, Number(e.target.value)),
opts: (r.o || []).map((o) => ({ name: o, on: o === v, ink: o === v ? '#FFD25A' : '#D9CFB8', bg: o === v ? 'rgba(255,210,0,.16)' : '#000', go: () => put(r.name, o) })) }; };
const eg = { name: 'Ysolde', dest: "Light's Hope", price: '1g 50s', service: 'Shuklock', keyword: '123', paid: '1g', due: '50s', reason: 'left without paying', places: "Light's Hope", summoner: 'Harlan', caster: 'Shuklock' };
const said = { name: 'Name', dest: 'Place', price: 'Price', service: 'My name', keyword: 'Request word', paid: 'What they paid', due: 'What they owe', reason: 'Reason', places: 'My places', summoner: 'Summoner', caster: 'Who summons' };
const message = (m) => { const text = st.txt[m.name] ?? m.base, shown = text.replace(/\{(\w+)\}/g, (w, k) => eg[k] || w), open = st.msg === m.name, write = (t) => this.setState({ txt: { ...st.txt, [m.name]: t } });
const used = ['name', 'dest', 'price', 'service'].concat((m.base.match(/\{\w+\}/g) || []).map((w) => w.slice(1, -1)));
return { name: m.name, when: m.when, tag: m.tag, text, shown, open, arrow: open ? '\u25BE' : '\u25B8', flip: () => this.setState({ msg: open ? '' : m.name }), type: (e) => write(e.target.value), reset: () => write(m.base),
len: shown.length + ' of 255', lenInk: shown.length > 255 ? '#FF9C7A' : '#A89F8E', can: !!m.can, canWords: m.can || '', self: !!st.self[m.name], auto: () => this.setState({ self: { ...st.self, [m.name]: !st.self[m.name] } }),
chips: [...new Set(used)].map((k) => ({ name: '+ ' + said[k], add: () => write(text.replace(/\s*$/, '') + ' {' + k + '}') })) }; };
const msgs = this.messages();
let cards = [];
if (seek) all.forEach((p) => { const rows = p[3].flatMap((c) => c[2]).filter((r) => r.name.toLowerCase().includes(q)); const hits = p[1] === 'Messages' ? msgs.filter((m) => (m.name + ' ' + m.when + ' ' + m.tag).toLowerCase().includes(q)) : []; if (rows.length || hits.length) cards.push({ name: p[1], plain: true, fold: false, table: false, msgs: hits.map(message), rows: rows.map(row) }); });
else cards = all[st.page][3].map((c) => { const fold = c[0] === 'More', key = st.page + 'More', open = !fold || !!st.open[key]; return { name: c[0], fold, plain: !fold, me: c[1] === 'me', table: c[1] === 'table', msgs: c[1].startsWith('msgs:') ? msgs.filter((m) => m.at === c[1].slice(5)).map(message) : [], sum: c[1], arrow: open ? '\\u25BE' : '\\u25B8', flip: () => this.setState({ open: { ...st.open, [key]: !open } }), rows: open ? c[2].map(row) : [] }; });
const own = (st.set['Your note'] ?? 'Fast').trim(), gift = 'Gift: Powerful Poultice', with_ = st.set['Say the gift in my note'] ?? true, both = own ? own + ' - ' + gift : gift, name = (st.set['Name riders see'] ?? "Shuklock's Summons").trim() || 'Shuklock';
const me = { name, letter: name[0].toUpperCase(), note: !with_ ? own : both.length <= 32 ? both : gift, why: with_ && own && both.length > 32 ? 'Your note and the gift are too long together (32 letters at most), so riders see the gift.' : 'Place, fare and gift come from Places and gifts. The wait is worked out from your riders.' };
const nav = ['DRIVING', 'RIDING', 'WARMO'].map((g) => ({ name: g, pages: all.map((p, i) => ({ p, i })).filter((x) => x.p[0] === g).map((x) => { const on = !seek && x.i === st.page; return { name: x.p[1], ink: on ? '#FFD25A' : '#ECE6DA', bg: on ? 'rgba(199,163,77,.12)' : 'transparent', bar: on ? 'inset 2px 0 0 #FFD98A' : 'none', go: () => this.setState({ page: x.i, q: '' }) }; }) }));
const step = (i, d) => () => this.setState({ many: st.many.map((n, j) => j === i ? Math.max(1, Math.min(20, n + d)) : n) });
const places = [["Light's Hope", '1g 50s', 'Powerful Poultice'], ["Un'Goro Crater", '2g', 'Anti-Venom'], ['Everlook', '1g 25s', 'Conjured water'], ['Everywhere else', '1g', '']].map((p, i) => ({ place: p[0], fare: p[1], gift: p[2] || 'Drop an item here', has: !!p[2], tint: p[2] ? '#ECE6DA' : '#A89F8E', n: st.many[i], less: step(i, -1), more: step(i, 1) }));
return { nav, cards, places, me, q: st.q, find: (e) => this.setState({ q: e.target.value }), title: seek ? 'Found' : all[st.page][1], desc: seek ? '' : all[st.page][2], lost: seek && !cards.length };
}'''
open('Settings.dc.html','w').write(page('Warmo: Settings',st,stjs,1080,800,setcss))

# ---- first time on Drive
CHECK=svg('<path d="M4 10l4 5 8-11"/>',18)
def says(n,t,d): return f'''<div style="display:flex;align-items:center;gap:16px;padding:10px 6px">{slot(46,'#FFD25A',n,'#FFD25A',20)}<div><div style="font-weight:600;color:#fff">{t}</div><div style="font-size:16px;line-height:22px;color:#B9B0A0;padding-top:2px">{d}</div></div></div>'''
learn=f'''<div style="width:640px;height:894px;box-sizing:border-box;padding:92px 24px 0;position:relative;background:#2b3029;font-family:Inter,system-ui,sans-serif;font-size:18px;color:#ECE6DA">
<div style="{PANEL};height:778px;display:flex;flex-direction:column">
{head('Drive')}
<div style="height:86px"></div>
<div style="text-align:center;padding-top:10px"><h1 style="margin:0;font-family:Marcellus,serif;font-weight:400;font-size:30px;line-height:38px;color:#FFD25A">{{{{title}}}}</h1><div style="font-size:16px;line-height:22px;color:#B9B0A0">{{{{sub}}}}</div></div>
<div style="padding:8px 60px 4px">{DIV}</div>
<div style="flex:1;padding:6px 28px 0">
<sc-if value="{{{{s0}}}}" hint-placeholder-val="{{{{true}}}}"><div>
{says('1','A rider books you','Warmo invites them to your group.')}
{says('2','You click the orb','It summons them. Two other people click the portal.')}
{says('3','They land and pay you','They open a trade. Check the gold, then click Trade.')}
<div style="margin-top:14px;padding:12px 16px;border:1px solid rgba(199,163,77,.35);border-radius:4px;background:rgba(0,0,0,.4);display:flex;gap:28px;font-size:16px"><span style="display:flex;align-items:center;gap:8px"><span style="display:inline-flex;color:#8ED1A5">{CHECK}</span>Ritual of Summoning</span><span style="display:flex;align-items:center;gap:8px"><span style="display:inline-flex;color:#8ED1A5">{CHECK}</span>14 Soul Shards</span></div>
</div></sc-if>
<sc-if value="{{{{s1}}}}" hint-placeholder-val="{{{{false}}}}"><div>
<div style="display:flex;align-items:center;gap:12px;height:68px;padding:0 10px;border-radius:4px;background:rgba(199,163,77,.13)">
{slot(42,'#D9AE82','P','#D9AE82')}<div style="flex:1"><div style="font-weight:600;color:#D9AE82">Practice rider</div><div style="font-size:15px;color:#FFE09A">{{{{rider}}}}</div></div>
<div style="width:110px"><div style="font-size:14px;font-weight:600;color:#FFE09A;padding-bottom:6px">{{{{stage}}}}</div><div style="display:flex;gap:4px"><sc-for list="{{{{pips}}}}" as="k" hint-placeholder-count="5"><span style="flex:1;height:5px;background:{{{{k}}}}"></span></sc-for></div></div></div>
<div style="margin-top:18px;padding:16px 18px;border:1px solid #FFD25A;border-radius:6px;background:#17111C"><div style="font-weight:600;font-size:19px;color:#FFD25A">{{{{tipHead}}}}</div><div style="padding-top:6px;line-height:1.5;color:#ECE6DA">{{{{tip}}}}</div></div>
<sc-if value="{{{{paying}}}}" hint-placeholder-val="{{{{false}}}}"><div style="padding-top:14px">{tradebox('accept')}</div></sc-if>
<div style="padding:14px 4px;font-size:16px;color:#A89F8E">This is only practice. Nobody is invited and nothing is sent.</div>
</div></sc-if>
<sc-if value="{{{{s2}}}}" hint-placeholder-val="{{{{false}}}}"><div style="padding-top:8px">
<div style="display:flex;align-items:center;gap:16px;padding:12px 6px"><span style="{SLOT.format(s=52,c='#FFD25A')};color:#FFD25A">{PIN}</span><div style="flex:1"><div style="font-size:15px;color:#A89F8E">You summon people to</div><div style="font-size:20px;font-weight:600;color:#fff">Light's Hope Chapel</div></div></div>
<div style="padding:0 6px 14px 74px;font-size:16px;line-height:1.45;color:#B9B0A0">It's always the place you're standing at. Walk somewhere else and it changes by itself.</div>
<div style="display:flex;align-items:center;gap:16px;padding:16px 6px 12px;border-top:1px solid rgba(199,163,77,.25)"><span style="{SLOT.format(s=52,c='#FFD25A')};color:#FFD25A">{COIN}</span><div style="flex:1"><div style="font-size:15px;color:#A89F8E">Each rider pays you</div><div style="font-size:20px;font-weight:600;color:#fff">{{{{fare}}}}</div></div><button onClick="{{{{less}}}}" aria-label="Lower my fare" class="gb" style="width:48px;height:48px;font-size:22px">&minus;</button><button onClick="{{{{more}}}}" aria-label="Raise my fare" class="gb" style="width:48px;height:48px;font-size:22px">+</button></div>
<div style="padding:0 6px 0 74px;font-size:16px;line-height:1.45;color:#C9A2F2">{{{{others}}}}</div>
</div></sc-if>
<sc-if value="{{{{s3}}}}" hint-placeholder-val="{{{{false}}}}"><div style="padding-top:4px">
<div style="display:flex;justify-content:center;gap:34px;padding:6px 0 16px"><sc-for list="{{{{seats}}}}" as="k" hint-placeholder-count="3"><div style="width:120px;display:flex;flex-direction:column;align-items:center;gap:8px"><span style="{SLOT.format(s=64,c='{{k.rim}}')};font-size:24px;font-weight:700;color:{{{{k.rim}}}}">{{{{k.letter}}}}</span><span style="font-weight:600;color:{{{{k.ink}}}}">{{{{k.name}}}}</span><span style="font-size:15px;color:#A89F8E">{{{{k.does}}}}</span></div></sc-for></div>
<button onClick="{{{{friend}}}}" class="gb" style="display:flex;width:100%;align-items:center;min-height:60px;padding:0 16px;text-align:left;margin-bottom:10px"><span style="flex:1"><span style="display:block;font-size:17px;font-weight:600">I have someone</span><span style="display:block;font-size:15px;color:#B9B0A0;padding-top:2px">Invite a friend, any class works</span></span></button>
<button onClick="{{{{friend}}}}" class="gb" style="display:flex;width:100%;align-items:center;min-height:60px;padding:0 16px;text-align:left"><span style="flex:1"><span style="display:block;font-size:17px;font-weight:600">Find clickers for me</span><span style="display:block;font-size:15px;color:#B9B0A0;padding-top:2px">Asks players near you who said they can click</span></span></button>
<div style="padding:14px 4px 0;font-size:16px;line-height:1.45;color:{{{{seatInk}}}}">{{{{seatWords}}}}</div>
</div></sc-if>
<sc-if value="{{{{s4}}}}" hint-placeholder-val="{{{{false}}}}"><div>
<div style="display:flex;align-items:center;gap:16px;padding:10px 6px"><span style="{SLOT.format(s=46,c='#A8895A')};color:#FFD25A">{PIN}</span><span style="flex:1">Light's Hope Chapel</span></div>
<div style="display:flex;align-items:center;gap:16px;padding:10px 6px"><span style="{SLOT.format(s=46,c='#A8895A')};color:#FFD25A">{COIN}</span><span style="flex:1">{{{{fare}}}} a ride</span></div>
<div style="display:flex;align-items:center;gap:16px;padding:10px 6px"><span style="{SLOT.format(s=46,c='#A8895A')};color:#FFD25A;font-weight:700">3</span><span style="flex:1">You, Oswin and Bea</span></div>
<div style="margin-top:12px;padding:14px 4px;border-top:1px solid rgba(199,163,77,.25);line-height:1.5;color:#B9B0A0">From here the orb always tells you what to do next. When it glows, click it.</div>
</div></sc-if>
</div>
<div style="display:flex;align-items:center;gap:12px;padding:12px 20px 18px">
<button onClick="{{{{back}}}}" class="gb" style="width:150px;height:48px;font-size:17px;visibility:{{{{backShown}}}}">Back</button>
<div style="flex:1;display:flex;justify-content:center;gap:9px" role="img" aria-label="{{{{where}}}}"><sc-for list="{{{{dots}}}}" as="k" hint-placeholder-count="5"><span style="width:10px;height:10px;border-radius:50%;background:{{{{k}}}}"></span></sc-for></div>
<button onClick="{{{{go}}}}" class="gb" style="width:150px;height:48px;font-size:17px;font-weight:600;background:{{{{goBg}}}};visibility:{{{{goShown}}}}">{{{{goWord}}}}</button>
</div>
</div>
<div style="position:absolute;left:215px;top:12px;width:210px;height:210px">
{orb(210,'press','<span style="position:absolute;left:0;right:0;top:84px;font-size:30px;font-weight:700;color:#fff;text-shadow:0 0 6px #000,0 2px 4px #000">{{mid}}</span>'+COUNT,'title')}
</div>
</div>'''
learnjs='''state = { at: 0, ride: 0, cost: 150, crew: 1 };
renderVals() {
const { at, ride, cost, crew } = this.state, put = (o) => () => this.setState(o);
const money = (c) => [c >= 100 ? Math.floor(c / 100) + 'g' : '', c % 100 ? c % 100 + 's' : ''].filter(Boolean).join(' ');
const off = '0 0 0 rgba(0,0,0,0)', gold = '0 0 34px 6px rgba(255,210,90,.6)', purple = '0 0 44px 12px rgba(168,92,240,.8)';
const R = [
['Summon your rider', 'click the orb', 'In your group', 1, 'Gold glow means click', 'Your rider has joined your group. Click the orb and your character starts the summoning ritual.', '.9', '12s', gold, ''],
['Click the portal', 'click the orb again', 'Portal is open', 2, 'Purple means the portal is open', 'A summon needs three people. You click the portal, and so do two others.', '1', '4s', purple, ''],
['Your rider is paying', 'click Trade in the trade window', '1g 50s in the trade', 3, 'This click is yours', 'The game only lets you accept a trade by hand. Warmo checks the gold, puts your gift in and lights up the Trade button.', '.25', '40s', off, '1g 50s'],
['Paid', 'twice on the orb, once on Trade', 'Paid 1g 50s', 4, "That's all of it", 'After each ride the orb moves on to the next rider, or waits for one.', '.5', '30s', off, '']
];
const r = R[ride], full = crew === 3;
const T = [['Drive and get paid', 'a whole ride in three steps'], [r[0], r[1]], ['Your place and fare', 'you can change these any time'], ['Who clicks with you?', 'every summon needs three people'], ['Go online', 'click the orb to start']][at];
const look = at === 1 ? [r[6], r[7], r[8], r[9]] : at === 4 ? ['.75', '14s', gold, ''] : ['.35', '40s', off, ''];
const names = [['S', 'You', 'summons'], ['O', 'Oswin', 'clicks'], ['B', 'Bea', 'clicks']];
const pressed = () => { if (at === 1 && ride < 2) this.setState({ ride: ride + 1 }); else if (at === 4) this.setState({ at: 0, ride: 0, crew: 1 }); };
return { title: T[0], sub: T[1], lit: look[0], turn: look[1], glow: look[2], mid: look[3], shards: at === 1 && ride > 1 ? 13 : 14, press: pressed,
paying: at === 1 && ride === 2, accept: put({ ride: 3 }), s0: at === 0, s1: at === 1, s2: at === 2, s3: at === 3, s4: at === 4, rider: r[2], stage: ['Invited', 'Waiting', 'Summoned', 'Trading', 'Paid'][r[3]], pips: [0, 1, 2, 3, 4].map((i) => i <= r[3] ? '#FFD25A' : '#3A3340'), tipHead: r[4], tip: r[5],
fare: money(cost), less: put({ cost: Math.max(10, cost - 10) }), more: put({ cost: cost + 10 }), others: cost < 140 ? 'Others here take 1g 40s to 2g, so you are the cheapest.' : cost > 200 ? 'Others here take 1g 40s to 2g. Riders may pick them first.' : 'Others here take 1g 40s to 2g.',
seats: names.map((n, i) => i < crew ? { letter: n[0], name: n[1], does: n[2], rim: ['#A9AAF7', '#5FD0F0', '#F2A0C8'][i], ink: '#fff' } : { letter: '', name: 'Empty', does: 'clicks', rim: '#5A5348', ink: '#A89F8E' }), friend: put({ crew: Math.min(3, crew + 1) }),
seatWords: full ? 'All three are here. You are ready.' : "Riders can't see you until all three are here. You can do this later, too.", seatInk: full ? '#8ED1A5' : '#B9B0A0',
back: put({ at: Math.max(0, at - 1), ride: 0 }), backShown: at ? 'visible' : 'hidden', go: put(at === 0 ? { at: 1, ride: 0 } : { at: Math.min(4, at + 1) }), goShown: at === 4 ? 'hidden' : 'visible', goWord: at === 0 ? 'Try a ride' : at === 1 && ride < 3 ? 'Skip' : at === 3 && !full ? 'Later' : 'Next', goBg: at === 1 && ride < 3 || at === 3 && !full ? 'rgba(0,0,0,.55)' : 'rgba(255,210,0,.18)',
where: 'Step ' + (at + 1) + ' of 5', dots: [0, 1, 2, 3, 4].map((i) => i === at ? '#FFD25A' : i < at ? '#8C7236' : '#3A3340') };
}'''
open('Learn.dc.html','w').write(page('Warmo: first time driving',learn,learnjs,640,894))
nolock=f'''<div style="width:640px;height:894px;box-sizing:border-box;padding:92px 24px 0;position:relative;background:#2b3029;font-family:Inter,system-ui,sans-serif;font-size:18px;color:#ECE6DA">
<div style="{PANEL};height:778px;display:flex;flex-direction:column">
{head('Drive')}
<div style="height:86px"></div>
<div style="text-align:center;padding-top:10px"><h1 style="margin:0;font-family:Marcellus,serif;font-weight:400;font-size:30px;line-height:38px;color:#FFD25A">Only warlocks can summon</h1><div style="font-size:16px;line-height:22px;color:#B9B0A0">but every summon needs you too</div></div>
<div style="padding:8px 60px 4px">{DIV}</div>
<div style="flex:1;padding:10px 28px 0">
{says('1','Say that you can click','Warlocks near you who are short see your name.')}
{says('2','Join one','Their group invites are accepted for you.')}
{says('3','Click the portal, get a share','Your orb glows when it is time to click.')}
</div>
<div style="padding:0 20px 18px;display:flex;flex-direction:column;gap:10px"><a href="FindCrew.dc.html" class="gb" style="display:flex;align-items:center;justify-content:center;height:52px;font-size:18px;font-weight:600;text-decoration:none;background:rgba(255,210,0,.18)">I can click</a><a href="Ride.dc.html" class="gb" style="display:flex;align-items:center;justify-content:center;height:48px;font-size:17px;text-decoration:none">I just want a ride</a></div>
</div>
<div style="position:absolute;left:215px;top:12px;width:210px;height:210px"><img src="{S}" alt="" style="position:absolute;width:210px"><img src="{P}" alt="" style="position:absolute;left:22px;top:22px;width:167px;opacity:.3"><img src="{R}" alt="" style="position:absolute;width:210px"></div>
</div>'''
open('NotWarlock.dc.html','w').write(page('Warmo: Drive for other classes',nolock,'renderVals() { return {}; }',640,894))
# ---- crew and gold
def shell(tab,h,inner,orbtext=''):
    return f'''<div style="width:640px;height:{h}px;box-sizing:border-box;padding:70px 24px 0;position:relative;background:#2b3029;font-family:Inter,system-ui,sans-serif;font-size:18px;color:#ECE6DA">
<div style="{PANEL};height:{h-94}px;display:flex;flex-direction:column">
{head(tab)}
{inner}
</div>
<div style="position:absolute;left:255px;top:12px;width:130px;height:130px"><img src="{S}" alt="" style="position:absolute;width:130px;height:130px"><img class="mv" src="{P}" alt="" style="position:absolute;left:13px;top:13px;width:104px;height:104px;opacity:.55;animation:spin 30s linear infinite"><img src="{R}" alt="" style="position:absolute;width:130px;height:130px">{orbtext}</div>
</div>'''
crew=shell('Crew',964,f'''<div style="display:flex;justify-content:center;padding-top:36px">{SEG % 'tabs'}</div>
<div style="padding:6px 60px 0">{DIV}</div>
<sc-if value="{{{{mine}}}}" hint-placeholder-val="{{{{true}}}}">
<div style="flex:1;min-height:0;display:flex;flex-direction:column">
<div style="flex:1;padding:0 18px;min-height:0">
<sc-if value="{{{{helping}}}}" hint-placeholder-val="{{{{false}}}}"><div style="padding:6px 6px 4px;color:#ECE6DA;line-height:1.45">You're in <b style="color:#A9AAF7">Shuklock's</b> crew. Your orb glows when there is a portal to click.</div></sc-if>
<sc-for list="{{{{stations}}}}" as="g" hint-placeholder-count="2">
<div style="padding-bottom:10px">
<div style="display:flex;align-items:center;gap:12px;height:44px;padding:0 6px;box-shadow:inset 0 -1px 0 rgba(199,163,77,.3)">
<span style="font-weight:600;color:#FFD25A">{{{{g.place}}}}</span><span style="font-size:15px;color:{{{{g.ink}}}}">{{{{g.state}}}}</span><sc-if value="{{{{g.lack}}}}" hint-placeholder-val="{{{{false}}}}"><button onClick="{{{{g.find}}}}" class="gb" style="height:32px;padding:0 12px;font-size:15px">Find one</button></sc-if><span style="flex:1"></span>
<span style="display:flex;gap:5px" role="img" aria-label="{{{{g.seatWords}}}}"><sc-for list="{{{{g.seats}}}}" as="k" hint-placeholder-count="3"><span style="width:18px;height:18px;border-radius:50%;box-sizing:border-box;border:2px solid {{{{k.rim}}}};background:{{{{k.fill}}}}"></span></sc-for></span>
</div>
<sc-for list="{{{{g.people}}}}" as="m" hint-placeholder-count="3">
<div style="display:flex;align-items:center;gap:12px;height:62px;padding:0 2px 0 6px;border-radius:4px;background:{{{{m.bg}}}};opacity:{{{{m.dim}}}}">
<span style="{SLOT.format(s=42,c='{{m.color}}')};font-size:17px;font-weight:700;color:{{{{m.color}}}}">{{{{m.letter}}}}</span>
<div style="flex:1;min-width:0"><div style="font-weight:600;color:{{{{m.color}}}}">{{{{m.name}}}}</div><div style="font-size:15px;color:#B9B0A0;white-space:nowrap">{{{{m.about}}}}</div></div>
<div style="width:92px;text-align:right"><div style="font-weight:600;color:#FFE09A">{{{{m.share}}}}</div><div style="font-size:14px;color:#A89F8E">{{{{m.did}}}}</div></div>
<button onClick="{{{{m.press}}}}" class="gb" style="width:98px;height:40px;font-size:16px;color:{{{{m.wink}}}}">{{{{m.role}}}}</button>
<button aria-label="{{{{m.drop}}}}" class="ic" style="width:32px;visibility:{{{{m.canDrop}}}}">{svg('<path d="M6 6l8 8M14 6l-8 8"/>',16)}</button>
</div>
</sc-for>
</div>
</sc-for>
</div>
<sc-if value="{{{{helping}}}}" hint-placeholder-val="{{{{false}}}}"><div style="padding:14px 24px 18px;border-top:1px solid rgba(199,163,77,.3)"><div style="display:flex;align-items:baseline;gap:12px"><span style="flex:1;font-weight:600;color:#FFD25A">Your share this shift</span><span style="font-size:24px;font-weight:600;color:#fff">{{{{myShare}}}}</span></div><div style="padding:4px 0 14px;font-size:15px;color:#B9B0A0">9 clicks. Shuklock pays you by trade.</div><button onClick="{{{{leave}}}}" class="gb" style="width:100%;height:48px;font-size:17px">{{{{leaveWord}}}}</button></div></sc-if>
<sc-if value="{{{{leading}}}}" hint-placeholder-val="{{{{true}}}}"><div>
<div style="padding:12px 24px;border-top:1px solid rgba(199,163,77,.3)">
<div style="display:flex;align-items:center;gap:12px;min-height:40px"><span style="font-weight:600;color:#FFD25A">Split this shift</span><span style="color:#fff;font-weight:600">{{{{total}}}}</span><span style="flex:1"></span>{SEG % 'ways'}</div>
<div style="display:flex;align-items:center;gap:12px;min-height:40px;visibility:{{{{partShown}}}}"><span style="flex:1;color:#ECE6DA">Warlocks' part</span><input type="range" aria-label="Warlocks' part" min="0" max="100" step="5" value="{{{{part}}}}" onInput="{{{{setPart}}}}" style="width:210px;accent-color:#C7A34D"><span style="width:50px;text-align:right;color:#FFD25A">{{{{part}}}}%</span></div>
<div style="font-size:15px;color:#A89F8E;line-height:1.4">Pay your crew by trade. The addon never moves gold.</div>
</div>
<div style="display:flex;gap:10px;padding:0 20px 18px"><button onClick="{{{{call}}}}" class="gb" style="flex:1.4;height:48px;font-size:17px;font-weight:600;color:{{{{callInk}}}};background:{{{{callBg}}}}">{{{{callWord}}}}</button><button onClick="{{{{adding}}}}" class="gb" style="flex:1;height:48px;font-size:17px">Add someone</button></div>
</div></sc-if>
</div>
</sc-if>
<sc-if value="{{{{add}}}}" hint-placeholder-val="{{{{false}}}}">
<div style="flex:1;padding:4px 18px 18px;display:flex;flex-direction:column">
<div style="display:flex;align-items:center;gap:6px;height:48px"><button onClick="{{{{backToCrew}}}}" aria-label="Back to my crew" class="ic">{svg('<path d="M12 4l-6 6 6 6"/>')}</button><h2 style="margin:0;font-size:20px;font-weight:600;color:#FFD25A">Add someone to my crew</h2></div>
<div style="display:flex;gap:10px;padding:4px 6px 6px"><input aria-label="Their name" placeholder="Their name" value="{{{{who}}}}" onInput="{{{{typing}}}}" style="flex:1;min-width:0;height:46px;box-sizing:border-box;padding:0 14px;font-family:inherit;font-size:18px;color:#fff;background:#000;border:1px solid rgba(199,163,77,.7);border-radius:4px"><button onClick="{{{{askWho}}}}" class="gb" style="width:118px;height:46px;font-size:17px;font-weight:600">Ask them</button></div>
<div style="padding:4px 6px 8px;font-size:15px;line-height:1.45;color:#B9B0A0">They say yes once. After that, your group invites are accepted for them.</div>
<sc-for list="{{{{lists}}}}" as="g" hint-placeholder-count="2">
<section>
<div style="height:36px;padding:12px 6px 0;box-sizing:border-box;font-size:15px;line-height:18px;color:#A89F8E;box-shadow:inset 0 -1px 0 rgba(199,163,77,.3)">{{{{g.name}}}}</div>
<sc-for list="{{{{g.list}}}}" as="m" hint-placeholder-count="3">
<div style="display:flex;align-items:center;gap:12px;height:62px;padding:0 6px"><span style="{SLOT.format(s=42,c='{{m.color}}')};font-size:17px;font-weight:700;color:{{{{m.color}}}}">{{{{m.letter}}}}</span><div style="flex:1;min-width:0"><div style="font-weight:600;color:{{{{m.color}}}}">{{{{m.name}}}}</div><div style="font-size:15px;color:{{{{m.tone}}}}">{{{{m.about}}}}</div></div><sc-if value="{{{{m.word}}}}" hint-placeholder-val="{{{{true}}}}"><button onClick="{{{{m.go}}}}" class="gb" style="width:138px;height:42px;font-size:16px">{{{{m.word}}}}</button></sc-if></div>
</sc-for>
</section>
</sc-for>
</div>
</sc-if>
<sc-if value="{{{{finding}}}}" hint-placeholder-val="{{{{false}}}}">
<div style="flex:1;padding:6px 18px 18px;display:flex;flex-direction:column;gap:22px">
<sc-for list="{{{{finds}}}}" as="f" hint-placeholder-count="2">
<section>
<div style="display:flex;align-items:center;gap:14px;padding:6px 6px 10px;box-shadow:inset 0 -1px 0 rgba(199,163,77,.3)"><div style="flex:1"><h2 style="margin:0;font-size:19px;font-weight:600;color:#FFD25A">{{{{f.title}}}}</h2><div style="font-size:15px;line-height:21px;color:#B9B0A0;padding-top:3px">{{{{f.about}}}}</div></div><button onClick="{{{{f.flip}}}}" aria-pressed="{{{{f.on}}}}" class="gb" style="width:104px;height:44px;font-size:17px;font-weight:600;background:{{{{f.bg}}}}">{{{{f.word}}}}</button></div>
<sc-for list="{{{{f.list}}}}" as="m" hint-placeholder-count="3">
<div style="display:flex;align-items:center;gap:12px;height:62px;padding:0 6px">
<span style="{SLOT.format(s=42,c='{{m.color}}')};font-size:17px;font-weight:700;color:{{{{m.color}}}}">{{{{m.letter}}}}</span>
<div style="flex:1;min-width:0"><div style="font-weight:600;color:{{{{m.color}}}}">{{{{m.name}}}}</div><div style="font-size:15px;color:#B9B0A0;white-space:nowrap">{{{{m.about}}}}</div></div>
<button onClick="{{{{m.go}}}}" class="gb" style="width:104px;height:42px;font-size:16px;color:{{{{m.ink}}}}">{{{{m.word}}}}</button>
</div>
</sc-for>
<sc-if value="{{{{f.empty}}}}" hint-placeholder-val="{{{{false}}}}"><div style="padding:20px 6px;color:#A89F8E">{{{{f.none}}}}</div></sc-if>
</section>
</sc-for>
</div>
</sc-if>''')
crewjs='''state = { tab: 'START', way: 'By clicks', part: 60, roles: {}, ask: true, offer: false, sent: {}, add: ADD, who: '', called: false, asked: { Bea: 'wait', Dorrit: 'mute' }, help: HELP };
call() { if (this.state.called) return; this.setState({ called: 'out' }); setTimeout(() => this.setState({ called: 'in' }), 1400); }
renderVals() {
'''+PICK+'''
const L = [
['Shuklock (you)', '#A9AAF7', "Light's Hope", 'W', 8, 'Next to cast, 14 shards'],
['Harlan', '#A9AAF7', "Light's Hope", 'W', 4, 'In your group, 22 shards'],
['Ysolde', '#5FD0F0', "Light's Hope", 'C', 9, 'In your group'],
['Brannock', '#FFF27A', "Light's Hope", 'C', 3, 'Not in your group'],
['Maribeth', '#A9AAF7', 'Everlook', 'W', 2, 'Own group, 9 shards'],
['Tamsin', '#B5E07A', 'Everlook', 'C', 2, 'Own group']
];
const help = this.state.help, total = 2100, equal = this.state.way === 'Equal', sum = (k) => L.filter((m) => m[3] === k).reduce((a, m) => a + m[4], 0), W = sum('W'), C = sum('C');
const share = (m) => equal ? total / L.length : m[3] === 'W' ? total * this.state.part / 100 * m[4] / W : total * (100 - this.state.part) / 100 * m[4] / C;
const people = L.map((m, i) => { const away = m[0] === 'Brannock', out = away && this.state.called !== 'in', warlock = m[1] === '#A9AAF7', rest = !!this.state.roles[m[0]]; return { at: m[2], k: m[3], here: !out, name: help ? { 'Shuklock (you)': 'Shuklock', Ysolde: 'Ysolde (you)' }[m[0]] || m[0] : m[0], letter: m[0][0], color: m[1], about: rest ? 'Only clicks for now' : away && !out ? 'In your group' : away && this.state.called ? 'Invited, joins by itself' : m[5], share: money(Math.round(share(m) / 10) * 10), did: m[4] + (m[3] === 'W' ? ' summons' : ' clicks'), role: help && out ? 'Away' : out ? 'Invite' : warlock ? rest ? 'Clicks' : 'Summons' : 'Clicks', wink: !help && (warlock || out) ? '#FFD25A' : '#A89F8E', press: () => help ? null : out ? this.call() : warlock && this.setState({ roles: { ...this.state.roles, [m[0]]: !rest } }), bg: (help ? i === 2 : i === 0) ? 'rgba(199,163,77,.13)' : 'transparent', dim: out ? .7 : 1, canDrop: help || i === 0 ? 'hidden' : 'visible', drop: 'Remove ' + m[0] }; });
const stations = ["Light's Hope", 'Everlook'].map((place) => { const all = people.filter((m) => m.at === place), here = all.filter((m) => m.here), n = Math.min(3, here.length), ready = n === 3; return { place, people: all, lack: !ready && !help, find: () => this.setState({ tab: 'Find crew' }), state: ready ? 'Ready' : 'Needs ' + (3 - n) + ' more to click', ink: ready ? '#8ED1A5' : '#8CC9F0', seatWords: n + ' of 3 here', seats: [0, 1, 2].map((i) => ({ rim: here[i] ? here[i].color : '#5A5348', fill: here[i] ? here[i].color : 'transparent' })) }; });
const st = this.state, near = (color, name, about, word, done) => ({ color, name, letter: name[0], about, word: st.sent[name] ? done : word, ink: st.sent[name] ? '#A89F8E' : '#FFD25A', go: () => this.setState({ sent: { ...st.sent, [name]: true } }) });
const finds = [
{ title: 'I need clickers', about: st.ask ? 'Asking players near you. Stops by itself in 28 min.' : 'Asks players near you who said they can click.', on: st.ask, flip: () => this.setState({ ask: !st.ask }), none: 'Not asking right now.', list: st.ask ? [near('#5FD0F0', 'Oswin', "Light's Hope, wants to click", 'Invite', 'Invited'), near('#F2A0C8', 'Bea', "Light's Hope, wants to click", 'Invite', 'Invited'), near('#D9AE82', 'Pell', 'Stratholme, wants to click', 'Invite', 'Invited')] : [] },
{ title: 'I can click for others', about: st.offer ? "You're on the list. Warlocks near you can invite you." : 'Agree on your share before you start.', on: st.offer, flip: () => this.setState({ offer: !st.offer }), none: 'Nobody is looking right now.', list: [near('#A9AAF7', 'Grim Rides', "Light's Hope, needs 2 clickers", 'Offer', 'Offered'), near('#A9AAF7', 'Corvane', 'Stratholme, needs 1 clicker', 'Offer', 'Offered')] }
].map((f) => ({ ...f, empty: !f.list.length, word: f.on ? 'Stop' : 'Start', bg: f.on ? 'rgba(255,210,0,.16)' : 'rgba(0,0,0,.55)' }));
const P = { Bea: ['#F2A0C8'], Dorrit: ['#D9AE82'], Pell: ['#5FD0F0', 'In your group, not your crew'], Tobin: ['#FFF27A', 'Clicked for you before'] };
const ask = (name) => () => name.trim() && this.setState({ who: '', asked: { ...st.asked, [name.trim()]: 'wait' } }), plain = (name) => () => this.setState({ asked: { ...st.asked, [name]: 'plain' } });
const one = (name, about, tone, word, go) => ({ name, letter: name[0], color: (P[name] || ['#fff'])[0], about, tone, word, go });
const askedRows = Object.keys(st.asked).map((name) => ({ wait: one(name, 'Asked, waiting for their yes', '#FFE09A', '', null), mute: one(name, 'No answer, may not have the addon', '#8CC9F0', 'Add as clicker', plain(name)), plain: one(name, 'In your crew. Clicks the portal by hand', '#8ED1A5', '', null) }[st.asked[name]]));
const known = ['Pell', 'Tobin'].filter((n) => !st.asked[n]).map((n) => one(n, P[n][1], '#B9B0A0', 'Ask', ask(n)));
const lists = [{ name: 'Asked', list: askedRows }, { name: 'People you know', list: known }].filter((g) => g.list.length);
return { helping: !!help, leading: !help, myShare: people[2].share, leave: () => this.setState({ sure: !st.sure }), leaveWord: st.sure ? 'Click again to leave' : 'Leave crew', add: st.tab === 'My crew' && st.add, adding: () => this.setState({ add: true }), backToCrew: () => this.setState({ add: false }), who: st.who, typing: (e) => this.setState({ who: e.target.value }), askWho: ask(st.who), lists,
call: () => this.call(), callWord: st.called === 'in' ? 'Everyone is here' : st.called ? 'Invited' : 'Invite my crew (1 missing)', callInk: st.called ? '#A89F8E' : '#FFD25A', callBg: st.called ? 'rgba(0,0,0,.55)' : 'rgba(255,210,0,.18)',
tabs: seg('tab', ['My crew', 'Find crew']), mine: st.tab === 'My crew' && !st.add, finding: st.tab === 'Find crew', finds, stations, total: money(total), ways: seg('way', ['By clicks', 'Equal']), part: this.state.part, partShown: equal ? 'hidden' : 'visible', setPart: (e) => this.setState({ part: Number(e.target.value) }) };
}'''
open('Crew.dc.html','w').write(page('Warmo: My crew',crew,crewjs.replace('START','My crew').replace('ADD','false').replace('HELP','false'),640,964))
open('FindCrew.dc.html','w').write(page('Warmo: Find crew',crew,crewjs.replace('START','Find crew').replace('ADD','false').replace('HELP','false'),640,964))
open('Helping.dc.html','w').write(page('Warmo: helping in a crew',crew,crewjs.replace('START','My crew').replace('ADD','false').replace('HELP','true'),640,964))
open('AddCrew.dc.html','w').write(page('Warmo: add someone to my crew',crew,crewjs.replace('START','My crew').replace('ADD','true').replace('HELP','false'),640,964))
asked=f'''<div style="width:520px;height:400px;box-sizing:border-box;padding:24px;background:#2b3029;font-family:Inter,system-ui,sans-serif;font-size:18px;color:#ECE6DA">
<div style="{PANEL};padding:22px 24px 24px">
<div style="display:flex;align-items:center;gap:16px"><span style="position:relative;width:64px;height:64px;flex:none"><img src="{S}" alt="" style="position:absolute;width:64px"><img src="{P}" alt="" style="position:absolute;left:7px;top:7px;width:50px"><img src="{R}" alt="" style="position:absolute;width:64px"></span><div><h1 style="margin:0;font-family:Marcellus,serif;font-weight:400;font-size:25px;line-height:30px;color:#FFD25A">Join Shuklock's crew?</h1><div style="font-size:16px;color:#B9B0A0;padding-top:3px">You'd click the portal for them</div></div></div>
<div style="padding:14px 0 4px">{DIV}</div>
<div style="line-height:1.5;padding-bottom:18px">Shuklock's group invites are accepted for you, and Warmo calls you when there is a portal to click. You can leave any time.</div>
<div style="display:flex;gap:10px"><button class="gb" style="flex:1;height:48px;font-size:17px;font-weight:600;background:rgba(255,210,0,.18)">Join</button><button class="gb" style="flex:1;height:48px;font-size:17px">No thanks</button></div>
</div>
</div>'''
open('Asked.dc.html','w').write(page('Warmo: asked to join a crew',asked,'renderVals() { return {}; }',520,400))
def stat(cap,val): return f'<div style="flex:1"><div style="font-size:14px;color:#A89F8E">{cap}</div><div style="font-size:19px;font-weight:600;color:#fff">{val}</div></div>'
gold=shell('Gold',964,f'''<div style="text-align:center;padding-top:32px"><h1 style="margin:0;font-family:Marcellus,serif;font-weight:400;font-size:40px;line-height:46px;color:#FFD25A">{{{{total}}}}</h1><div style="font-size:16px;line-height:22px;color:#B9B0A0">{{{{when}}}}</div></div>
<div style="display:flex;justify-content:center;gap:14px;padding:14px 0 16px">{SEG % 'sides'}{SEG % 'spans'}</div>
<div style="display:flex;gap:8px;padding:0 28px 14px;text-align:center">{stat('Rides','{{rides}}')}{stat('{{hourWord}}','{{hour}}')}{stat('Average ride','{{each}}')}{stat('{{tipWord}}','{{tips}}')}</div>
<div style="margin:0 24px;height:150px;display:flex;align-items:flex-end;gap:{{{{gap}}}};border-bottom:1px solid rgba(199,163,77,.4)">
<sc-for list="{{{{bars}}}}" as="k" hint-placeholder-count="7"><div title="{{{{k.tip}}}}" style="flex:1;min-width:0;display:flex;flex-direction:column;justify-content:flex-end;align-items:center;height:100%"><span style="font-size:14px;color:{{{{k.ink}}}};padding-bottom:4px;white-space:nowrap">{{{{k.top}}}}</span><span style="width:100%;height:{{{{k.h}}}};background:{{{{k.fill}}}}"></span></div></sc-for>
</div>
<div style="margin:0 24px;display:flex;gap:{{{{gap}}}};padding-top:6px"><sc-for list="{{{{bars}}}}" as="k" hint-placeholder-count="7"><span style="flex:1;min-width:0;text-align:center;font-size:14px;color:{{{{k.ink}}}};white-space:nowrap;overflow:visible">{{{{k.day}}}}</span></sc-for></div>
<div style="display:flex;align-items:center;padding:20px 24px 6px"><div style="flex:1;display:flex;align-items:center;gap:8px;height:38px;margin-right:12px;padding:0 10px;box-sizing:border-box;background:#000;border:1px solid rgba(199,163,77,.55);border-radius:3px;color:#C9B27A">{svg('<circle cx="9" cy="9" r="5.5"/><path d="M13 13l4 4"/>',16)}<input aria-label="{{{{findWord}}}}" placeholder="{{{{findWord}}}}" value="{{{{q}}}}" onInput="{{{{type}}}}" style="flex:1;min-width:0;height:34px;padding:0;font-family:inherit;font-size:16px;color:#fff;background:none;border:0"></div>{SEG % 'views'}</div>
<div style="flex:1;overflow:auto;padding:0 24px 14px;min-height:0">
<sc-for list="{{{{groups}}}}" as="g" hint-placeholder-count="2">
<div>
<div style="display:flex;height:34px;align-items:flex-end;padding-bottom:6px;box-sizing:border-box;font-size:15px;color:#A89F8E;box-shadow:inset 0 -1px 0 rgba(199,163,77,.25)"><span style="flex:1">{{{{g.name}}}}</span><span>{{{{g.sum}}}}</span></div>
<sc-for list="{{{{g.list}}}}" as="r" hint-placeholder-count="4"><div style="border-radius:4px;background:{{{{r.bg}}}}"><button onClick="{{{{r.flip}}}}" aria-expanded="{{{{r.open}}}}" class="ck" style="display:flex;width:100%;align-items:center;gap:12px;height:42px;padding:0 4px;margin:0;border:0;background:none;text-align:left;font-size:16px"><span style="width:{{{{r.w}}}};font-size:15px;color:#A89F8E">{{{{r.a}}}}</span><span style="flex:1;font-weight:600;color:{{{{r.color}}}}">{{{{r.b}}}}</span><span style="width:160px;color:#B9B0A0">{{{{r.c}}}}</span><span style="width:84px;text-align:right;font-weight:600;color:#FFE09A">{{{{r.gold}}}}</span></button>
<sc-if value="{{{{r.open}}}}" hint-placeholder-val="{{{{false}}}}"><div style="padding:2px 6px 12px 92px"><div style="padding-bottom:10px;font-size:15px;line-height:1.5;color:#B9B0A0">{{{{r.more}}}}</div><div style="display:flex;gap:8px"><button class="gb" style="height:38px;padding:0 14px;font-size:15px">Whisper</button><button class="gb" style="height:38px;padding:0 14px;font-size:15px">Invite</button><button class="gb" style="height:38px;padding:0 14px;font-size:15px">Block</button></div></div></sc-if></div></sc-for>
</div>
</sc-for>
</div>''')
goldjs='''state = { side: 'Earned', span: '7 days', view: 'Riders', q: '', who: 'Corvane' };
renderVals() {
'''+PICK+'''
const D = { Today: [['8 PM', 450], ['9 PM', 900], ['10 PM', 750]], '7 days': [['Thu', 1250], ['Fri', 2900], ['Sat', 4800], ['Sun', 3900], ['Mon', 0], ['Tue', 1650], ['Today', 2100]],
'30 days': Array.from({ length: 30 }, (_, i) => [i === 0 ? 'Dec 1' : i === 14 ? '15' : i === 29 ? 'Today' : '', i === 29 ? 2100 : [900, 0, 1400, 2600, 4100, 3300, 700][i % 7] + (i * 37) % 300]), 'All time': [['Sep', 5200], ['Oct', 14100], ['Nov', 31800], ['Dec', 52400]] };
const spent = this.state.side === 'Spent', list = D[this.state.span].map((d, i) => spent ? [d[0], [0, 125, 0, 250, 150, 0, 100][i % 7]] : d), total = list.reduce((a, d) => a + d[1], 0), top = Math.max(1, ...list.map((d) => d[1])), few = list.length < 10, rides = Math.max(1, Math.round(total / (spent ? 125 : 147)));
const hours = { Today: 2.5, '7 days': 19, '30 days': 74, 'All time': 146 }[this.state.span];
const bars = list.map((d, i) => { const now = i === list.length - 1; return { day: d[0], top: few ? d[1] ? spent ? money(d[1]) : Math.round(d[1] / 100) + 'g' : '0' : '', h: Math.round(d[1] / top * 120) + 'px', fill: now ? '#FFD25A' : '#8C7236', ink: now ? '#FFD25A' : '#A89F8E', tip: (d[0] || 'Day ' + (i + 1)) + ': ' + money(d[1]) }; });
const r = (a, b, color, c, gold) => ({ a, b, color, c, gold: money(gold), w: '76px' });
const ride = [{ name: 'Today', sum: '21g', list: [r('11:42 PM', 'Corvane', '#C9A2F2', "Light's Hope", 150), r('11:38 PM', 'Tamsin', '#B5E07A', "Light's Hope", 200), r('11:31 PM', 'Oswin', '#D9AE82', "Light's Hope", 150), r('10:57 PM', 'Bea', '#fff', 'Everlook', 125)] }, { name: 'Yesterday', sum: '16g 50s', list: [r('9:20 PM', 'Pell', '#5FD0F0', "Un'Goro Crater", 200), r('9:04 PM', 'Maribeth', '#FFF27A', 'Everlook', 125)] }];
const mine = [{ name: 'This week', sum: '', list: [r('Today', "Shuklock's Summons", '#A9AAF7', "Light's Hope", 100), r('Mon', 'Velka', '#A9AAF7', 'Stratholme', 150), r('Sun', 'Corvane', '#A9AAF7', "Un'Goro Crater", 250), r('Fri', 'Maribeth', '#A9AAF7', 'Everlook', 125)] }];
const p = (b, n, part) => ({ a: n + ' rides', b, color: '#fff', c: money(Math.round(total * part / n / 5) * 5) + ' a ride', gold: money(Math.round(total * part / 100) * 100), w: '76px' });
const place = [{ name: 'Most gold first', sum: '', list: [p("Light's Hope", Math.round(rides * .55), .55), p("Un'Goro Crater", Math.max(1, Math.round(rides * .18)), .25), p('Everlook', Math.max(1, Math.round(rides * .27)), .2)] }];
const w = (a, b, color, c, gold, more) => ({ ...r(a, b, color, c, gold), more });
const people = [{ name: 'Most rides first', sum: '', list: spent ? [w('4 rides', "Shuklock's Summons", '#A9AAF7', 'today', 450, "Light's Hope 3, Everlook 1"), w('2 rides', 'Corvane', '#A9AAF7', 'Sunday', 450, "Un'Goro Crater 2"), w('1 ride', 'Velka', '#A9AAF7', 'Monday', 150, 'Stratholme 1')] : [w('9 rides', 'Corvane', '#C9A2F2', 'today', 1400, "Light's Hope 6, Everlook 3. Always paid, tips now and then."), w('6 rides', 'Tamsin', '#B5E07A', 'today', 950, "Light's Hope 6. Always paid."), w('4 rides', 'Pell', '#5FD0F0', 'yesterday', 750, "Un'Goro Crater 4. Always paid."), w('3 rides', 'Oswin', '#D9AE82', 'today', 450, "Light's Hope 3. Always paid."), w('1 ride', 'Bea', '#fff', 'today', 125, 'Everlook 1. Paid.')] }];
const q = this.state.q.trim().toLowerCase(), base = this.state.view === 'Rides' ? spent ? mine : ride : this.state.view === 'Places' ? place : people;
const shown = base.map((g) => ({ ...g, list: g.list.filter((x) => (x.b + ' ' + x.c).toLowerCase().includes(q)).map((x) => { const open = !!x.more && this.state.who === x.b; return { ...x, open, bg: open ? 'rgba(199,163,77,.1)' : 'transparent', flip: () => this.setState({ who: open ? '' : x.b }) }; }) })).filter((g) => g.list.length);
return { q: this.state.q, type: (e) => this.setState({ q: e.target.value }), findWord: spent ? 'Find a driver' : 'Find a rider', total: money(total), when: { Today: 'since midnight', '7 days': 'in the last 7 days', '30 days': 'in the last 30 days', 'All time': spent ? 'since your first ride' : 'since you started driving' }[this.state.span], sides: seg('side', ['Earned', 'Spent']), hourWord: spent ? 'Time saved' : 'An hour open', tipWord: spent ? 'Tips given' : 'Tips', rides: String(rides), hour: spent ? Math.max(8, rides * 9) + ' min' : money(Math.round(total / hours / 10) * 10), each: money(spent ? Math.round(total / rides / 5) * 5 : 145), tips: money(Math.round(total * .06 / 10) * 10), bars, gap: few ? '14px' : '4px', spans: seg('span', ['Today', '7 days', '30 days', 'All time']), views: seg('view', ['Riders', 'Rides', 'Places']).map((v) => v.name === 'Riders' && spent ? { ...v, name: 'Drivers' } : v), groups: shown };
}'''
open('Gold.dc.html','w').write(page('Warmo: Gold',gold,goldjs,640,964))
import json
c=json.load(open('canvas.json')); c['title']='Warmo: Drive, Ride and Settings'
L=[('Ride',0,0,894,'Ride (book a driver)'),('Places',720,0,894,'Ride, with All places picked'),('Learn',1440,0,894,'Drive, the first time (click Try a ride)'),('Main',2160,0,894,'Drive (click the orb)'),('Near',2880,0,894,'Drive, with Fare open'),('NotWarlock',3600,0,894,'Drive, if you are not a warlock'),('Crew',0,1014,964,'Crew: my crew'),('AddCrew',720,1014,964,'Crew: add someone'),('FindCrew',1440,1014,964,'Crew: find crew'),('Helping',2160,1014,964,"Crew: you are helping someone"),('Gold',2880,1014,964,'Gold and history')]
c['boards']={n+'.dc.html':dict(x=x,y=y,w=640,h=h,title=t,is_interactive=True) for n,x,y,h,t in L}
c['boards'].update({'Asked.dc.html':dict(x=720,y=2098,w=520,h=400,title='What the person you ask sees'),'Compact.dc.html':dict(x=3600,y=1014,w=420,h=340,title='Shrunk to the orb'),'Settings.dc.html':dict(x=1320,y=2098,w=1080,h=800,title='Settings (every page opens)',is_interactive=True)})
c['order']=list(c['boards'])
c['notes']={'n1':dict(x=3600,y=1434,w=420,text="Drawn at 1.5x game size, with sample names and prices. The orb is Wuber's own big button: invite, summon, whisper, open the trade. Accepting the trade is always your own click on the game's Trade button. The number on it is your Soul Shards, as on Warlock Kit. Drag the orb to move Warmo, open or shrunk, any time out of combat. It opens and shrinks around the orb, so the orb stays put.")}
json.dump(c,open('canvas.json','w'))
