## The drawing at the top: a narwhal, a polar bear and a wizard's hat with the same table. Classes only; colours in style.nim.
import std/strformat

proc table(x, y, tilt: float): string =
  result = &"""<g transform="translate({x} {y}) rotate({tilt})"><rect class="h-paper" width="50" height="38" rx="3"/><rect class="h-head" width="50" height="9" rx="3"/>"""
  for r in 0 .. 2:
    for c in 0 .. 2:
      result.add &"""<rect class="h-cell c{c}" x="{5 + c * 15}" y="{13 + r * 8}" width="{[11, 8, 10][(r + c) mod 3]}" height="4" rx="1"/>"""
  result.add "</g>"

proc hero*(): string =
  let a = table(262, 30, -14)
  let b = table(434, 74, 6)
  let c = table(80, 88, -6)
  &"""<svg viewBox="0 0 640 300" role="img" aria-label="A narwhal holds a small table on its tusk. On the ice, a polar bear and a wizard's hat with eyes hold the same table.">
<rect class="h-sky" width="640" height="300"/>
<path class="h-aurora a1" d="M0 70C120 10 210 96 330 48S540 20 640 70v34C540 60 440 98 330 92S120 60 0 112Z"/>
<path class="h-aurora a2" d="M0 40C150 78 260 6 380 34S560 70 640 26v20C560 96 470 58 380 60S150 108 0 66Z"/>
<g class="h-star"><circle cx="40" cy="26" r="1.6"/><circle cx="188" cy="20" r="1.3"/><circle cx="352" cy="18" r="1.8"/><circle cx="600" cy="24" r="1.5"/><circle cx="560" cy="110" r="1.2"/><circle cx="216" cy="120" r="1.3"/><circle cx="20" cy="140" r="1.4"/></g>
<path class="h-sea" d="M0 206Q40 198 80 206T160 206T240 206T320 206T400 206T480 206T560 206T640 206V300H0Z"/>
<path class="h-ice" d="M0 186L176 186L196 206L168 222L0 226Z"/><path class="h-ice" d="M640 178L428 184L408 208L444 224L640 228Z"/>
<path class="h-iceshade" d="M0 212L186 210L168 222L0 226Z"/><path class="h-iceshade" d="M640 212L410 210L444 224L640 228Z"/>
<g class="h-wizard"><path class="h-hat" d="M10 178Q46 150 52 82Q72 90 66 104Q78 152 112 178Q62 194 10 178Z"/><path class="h-band" d="M25 164Q60 176 94 162L101 170Q60 186 18 172Z"/>
<circle class="h-eye" cx="50" cy="146" r="6"/><circle class="h-eye" cx="70" cy="146" r="6"/><circle class="h-pupil" cx="52" cy="146" r="2.6"/><circle class="h-pupil" cx="72" cy="146" r="2.6"/>
<path class="h-spark" d="M60 108l3 7 7 3-7 3-3 7-3-7-7-3 7-3Z"/></g>{c}
<g class="h-bear"><ellipse class="h-fur" cx="540" cy="146" rx="56" ry="36"/><rect class="h-fur" x="494" y="150" width="22" height="36" rx="9"/><rect class="h-fur" x="560" y="150" width="24" height="36" rx="9"/>
<circle class="h-fur" cx="484" cy="104" r="8"/><circle class="h-fur" cx="514" cy="98" r="8"/><ellipse class="h-fur" cx="498" cy="122" rx="27" ry="24"/><ellipse class="h-snout" cx="486" cy="131" rx="13" ry="9"/><ellipse class="h-pupil" cx="478" cy="127" rx="4.5" ry="3.4"/><circle class="h-pupil" cx="490" cy="115" r="2.7"/><circle class="h-pupil" cx="508" cy="115" r="2.7"/></g>{b}
<g class="h-narwhal"><path class="h-tusk" d="M284 173L292 62L298 172Z"/><path class="h-twist" d="M286 158l11 -6M287 142l9 -6M288 126l8 -5M289 110l6 -4M290 94l5 -4"/>
<path class="h-body" d="M244 214C244 178 270 164 298 166C346 168 366 200 394 214C410 222 420 214 428 200C438 192 444 198 440 208C452 206 456 214 446 220C432 230 418 240 392 240C350 252 246 254 244 214Z"/>
<path class="h-belly" d="M246 222C262 240 320 244 372 238C334 252 254 252 246 222Z"/><path class="h-fin" d="M306 232C312 250 330 258 342 254C338 244 334 238 328 232Z"/>
<g class="h-spot"><circle cx="322" cy="184" r="4"/><circle cx="340" cy="196" r="3"/><circle cx="352" cy="210" r="4"/><circle cx="374" cy="216" r="3"/><circle cx="326" cy="204" r="2.6"/></g>
<circle class="h-pupil" cx="270" cy="199" r="3.6"/><circle class="h-eye" cx="271" cy="198" r="1.2"/><path class="h-smile" d="M252 212Q260 219 270 213"/></g>{a}
<path class="h-front" d="M0 240Q40 230 80 240T160 240T240 240T320 240T400 240T480 240T560 240T640 240V300H0Z"/></svg>"""
