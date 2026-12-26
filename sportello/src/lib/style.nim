## The style module of the sportello page: every colour and CSS rule, from named tokens.
## The look of an Italian public counter (a sportello): an enamel blue sign, cream forms,
## a red queue ticket with its number, a yellow "your turn" light. The page's own blocks and the
## sportello widgets (decision cards, ask boxes, the dock) share the tokens.
## Fonts: Barlow Condensed (signs), Source Serif 4 (text), JetBrains Mono (code) from Google Fonts,
## the one remote host artifacts allow.
import std/json
import nimib

const
  fonts = """<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Barlow+Condensed:wght@500;700&family=Source+Serif+4:ital,opsz,wght@0,8..60,400;0,8..60,600;1,8..60,400&family=JetBrains+Mono:wght@400;600&display=swap" rel="stylesheet">"""

  search = """<meta name="claude:search" content="An explainer and working demo of agent-connected review for nimib pages: decision cards and question boxes a reader taps on a phone, a small Nim server where agents read and reply, and live replies under each block. Styled like an Italian post office counter, with queue tickets and an enamel blue sign. Similar to approval workflows and review tools.">
"""
  tokens* = {
    "--paper": "#f7f3ea", "--form": "#fffdf7", "--ink": "#1c1d21", "--muted": "#5f5c55",
    "--line": "#d8d0bf", "--sign": "#1d3f8f", "--sign-soft": "#e2e8f6", "--ticket": "#c8372d",
    "--ticket-soft": "#f8e1dd", "--light": "#f2c230", "--light-soft": "#fbf0c8", "--ok": "#2d6b45",
    "--ok-soft": "#dcefe2", "--agent": "#5b3c9a", "--agent-soft": "#ebe4f6",
    "--code-bg": "#fffdf7", "--out-bg": "#efe9dc",
    "--kw": "#5b3c9a", "--str": "#2d6b45", "--num": "#b4501d", "--com": "#7d7a72", "--type": "#1d3f8f",
    # the names the review mode (shared/review, tabelline's) reads
    "--surface": "#fffdf7", "--shade": "#efe9dc", "--secondary": "#f2c230", "--secondary-soft": "#fbf0c8",
    "--primary-text": "#c8372d", "--neutral-1": "#efe9dc",
    "--signfont": "\"Barlow Condensed\", \"Arial Narrow\", sans-serif",
    "--font": "\"Source Serif 4\", Georgia, serif",
    "--mono": "\"JetBrains Mono\", ui-monospace, Menlo, Consolas, monospace"}

  css = """
*{box-sizing:border-box}
html{-webkit-text-size-adjust:100%}
body{margin:0;background:var(--paper);color:var(--ink);font:400 17px/1.6 var(--font);
  padding:0 max(1rem,env(safe-area-inset-right)) 5rem max(1rem,env(safe-area-inset-left))}
[hidden]{display:none!important}
main{max-width:44rem;margin:0 auto}
header,footer{max-width:44rem;margin:0 auto;font-size:.85rem;color:var(--muted)}
header a,footer a{color:var(--muted)}
header code{background:none;font:inherit;padding:0}
h1,h2,h3,h4{font-family:var(--signfont);line-height:1.15;letter-spacing:.01em}
h1{font-size:2.5rem;margin:1.4rem 0 .4rem;background:var(--sign);color:#fff;padding:.5rem .8rem .6rem;
  border-radius:6px;box-shadow:inset 0 0 0 3px var(--sign),inset 0 0 0 5px #fff}
h1 small{display:block;font-size:1.05rem;font-weight:500;opacity:.9;margin-top:.2rem}
h2{font-size:1.75rem;margin:2.6rem 0 .6rem;border-bottom:3px solid var(--sign);padding-bottom:.15rem;color:var(--sign)}
h3{font-size:1.3rem;margin:1.8rem 0 .4rem}
a{color:var(--sign)}
code{font-family:var(--mono);font-size:.86em;background:var(--out-bg);padding:.05em .3em;border-radius:3px;overflow-wrap:anywhere}
body pre{background:var(--code-bg);border:1px solid var(--line);border-radius:6px;padding:.7rem .8rem;overflow-x:auto;margin:.8rem 0}
body pre > code{font:400 13px/1.5 var(--mono);background:none;padding:0;overflow-x:auto;display:block}
body pre.nb-output, body pre.out{background:var(--out-bg);font:400 13px/1.5 var(--mono)}
.hljs-keyword,.hljs-built_in{color:var(--kw);font-weight:600}.hljs-string{color:var(--str)}
.hljs-number,.hljs-literal{color:var(--num)}.hljs-comment{color:var(--com);font-style:italic}
.hljs-type,.hljs-title{color:var(--type)}
blockquote{margin:1rem 0;padding:.6rem .9rem;border-left:4px solid var(--light);background:var(--form)}
img{max-width:100%;height:auto}
figure{margin:1.2rem 0}
figure img{border:1px solid var(--line);border-radius:6px;display:block}
figcaption{font-size:.88rem;color:var(--muted);margin-top:.3rem}
.toc{margin:1rem 0;background:var(--form);border:1px solid var(--line);border-radius:6px;padding:.4rem 1rem}
.toc-label{display:block;font:700 .9rem var(--signfont);letter-spacing:.06em;text-transform:uppercase;color:var(--muted)}
.toc ol{margin:.3rem 0;padding-left:1.3rem}
.toc li{margin:.15rem 0}
.toc ol ol{font-size:.92rem}
.toc-up{font:500 .8rem var(--signfont);margin-left:.4em;text-decoration:none;color:var(--muted);white-space:nowrap;vertical-align:middle}

/* the page's blocks */
.lede{font-size:1.12rem}
.prompt{margin:1rem 0;border:1px solid var(--line);border-radius:6px;background:var(--form)}
.prompt figcaption{margin:0;padding:.35rem .8rem;border-bottom:1px dashed var(--line);font:500 .95rem var(--signfont);color:var(--muted)}
.prompt blockquote{margin:0;border:0;background:none;font-style:italic}
.principle{display:grid;grid-template-columns:auto 1fr;gap:.2rem .8rem;margin:1rem 0;padding:.7rem .9rem;
  background:var(--form);border:1px solid var(--line);border-left:6px solid var(--ticket);border-radius:6px}
.principle .ticket{grid-row:span 2;align-self:start;font:700 1.6rem/1 var(--signfont);color:#fff;background:var(--ticket);
  padding:.35rem .45rem;border-radius:4px;min-width:2.6rem;text-align:center}
.principle .ticket small{display:block;font-size:.6rem;letter-spacing:.08em;font-weight:500}
.principle h4{margin:0;font-size:1.25rem}
.principle p{margin:.1rem 0 0}
.principle .boo{grid-column:2;font-size:.9rem;color:var(--muted);margin-top:.3rem}
.note{margin:1rem 0;padding:.6rem .9rem;border-radius:6px;background:var(--sign-soft);border:1px solid var(--sign)}
.note.careful{background:var(--light-soft);border-color:var(--light)}
.note-label{display:block;font:700 .95rem var(--signfont);text-transform:uppercase;letter-spacing:.05em;color:var(--sign)}
.note.careful .note-label{color:#7a5a00}
.note p{margin:.2rem 0}
.flow{list-style:none;padding:0;margin:1rem 0;counter-reset:f}
.flow li{position:relative;padding:.45rem .7rem .45rem 3rem;margin:.35rem 0;background:var(--form);border:1px solid var(--line);border-radius:6px}
.flow li::before{counter-increment:f;content:counter(f);position:absolute;left:.6rem;top:.45rem;font:700 1.1rem/1.6 var(--signfont);
  background:var(--sign);color:#fff;width:1.7rem;text-align:center;border-radius:50%}
.flow li.agent::before{background:var(--agent)}
.flow li.person::before{background:var(--ticket)}
.shots{display:grid;grid-template-columns:repeat(auto-fit,minmax(15rem,1fr));gap:1rem;max-width:40rem}
.shots figure{max-width:20rem;margin:0 auto}
.shots figure{margin:0}
.tab-wrap{overflow-x:auto}

/* sportello: decision cards, ask boxes, the dock (client.nim fills them) */
.sp-decide,.sp-ask{margin:1.3rem 0;padding:.8rem .9rem 1rem;background:var(--form);border:2px solid var(--sign);border-radius:8px;
  box-shadow:4px 4px 0 var(--sign-soft)}
.sp-tag{display:inline-block;font:700 .78rem/1 var(--signfont);text-transform:uppercase;letter-spacing:.08em;color:#fff;
  background:var(--sign);padding:.25rem .45rem;border-radius:3px}
.sp-ask .sp-tag{background:var(--agent)}
.sp-q{font:700 1.3rem/1.2 var(--signfont);margin:.45rem 0 .6rem}
.sp-opts{display:grid;gap:.45rem}
.sp-opt{display:block;width:100%;text-align:left;font:inherit;color:var(--ink);background:var(--paper);border:1px solid var(--line);
  border-radius:6px;padding:.55rem .7rem;min-height:44px;cursor:pointer}
.sp-opt b{display:block;font:700 1.08rem/1.2 var(--signfont)}
.sp-opt span{display:block;font-size:.92rem;color:var(--muted);line-height:1.35}
.sp-opt.sp-rec b::after{content:"recommended";margin-left:.5rem;font:600 .7rem var(--mono);color:var(--ok);background:var(--ok-soft);
  padding:.05rem .3rem;border-radius:3px;vertical-align:middle}
.sp-opt.sp-chosen{border:2px solid var(--ticket);background:var(--ticket-soft)}
.sp-opt.sp-chosen b::before{content:"✓ ";color:var(--ticket)}
.sp-why,.sp-ask textarea,.sp-input{display:block;width:100%;margin:.5rem 0 0;font:16px/1.4 var(--font);color:var(--ink);
  background:#fff;border:1px solid var(--line);border-radius:6px;padding:.45rem .55rem}
.sp-why-label{display:block;margin-top:.6rem;font-size:.9rem;color:var(--muted)}
.sp-ask button,.sp-btn{display:inline-flex;align-items:center;font:600 1rem var(--signfont);letter-spacing:.03em;color:#fff;background:var(--sign);
  border:0;border-radius:6px;min-height:44px;padding:0 1rem;margin:.5rem .4rem 0 0;cursor:pointer;text-decoration:none}
.sp-status{margin-top:.5rem;font-size:.92rem}
.sp-status:empty{display:none}
.sp-who{font:500 .9rem var(--signfont);color:var(--muted)}
.sp-text{white-space:pre-wrap}
.sp-reply{margin:.45rem 0 0;padding:.45rem .65rem;border-radius:6px;background:var(--paper);border:1px solid var(--line)}
.sp-reply.sp-agent{background:var(--agent-soft);border-color:var(--agent)}
.sp-reply.sp-agent .sp-who{color:var(--agent)}
.sp-wait{font-style:italic;color:var(--muted);margin-top:.3rem}
.sp-wait::before{content:"";display:inline-block;width:.6rem;height:.6rem;border-radius:50%;background:var(--light);margin-right:.4rem;
  animation:sp-blink 1.2s infinite}
@keyframes sp-blink{50%{opacity:.25}}
mark.sp-mark{background:var(--light-soft);box-shadow:0 2px 0 var(--light);color:inherit}
.sp-dock{position:fixed;right:max(.7rem,env(safe-area-inset-right));bottom:calc(.7rem + env(safe-area-inset-bottom));z-index:47;
  display:flex;gap:.4rem;align-items:center}
body.rv-on .sp-dock{bottom:calc(4.8rem + env(safe-area-inset-bottom))}
.sp-dock-btn,.sp-ask-sel{font:700 1rem var(--signfont);letter-spacing:.03em;min-height:44px;padding:0 1rem;border-radius:22px;border:2px solid var(--sign);
  background:var(--form);color:var(--sign);box-shadow:0 2px 8px rgba(0,0,0,.18);cursor:pointer}
.sp-ask-sel{background:var(--light);border-color:var(--ink);color:var(--ink)}
.sp-panel{position:fixed;left:0;right:0;bottom:0;z-index:45;max-width:40rem;margin:0 auto;max-height:70vh;overflow-y:auto;
  background:var(--form);border-top:4px solid var(--sign);box-shadow:0 -4px 16px rgba(0,0,0,.15);
  padding:.8rem max(1rem,env(safe-area-inset-right)) calc(4.5rem + env(safe-area-inset-bottom)) max(1rem,env(safe-area-inset-left))}
.sp-panel-head{display:flex;flex-wrap:wrap;justify-content:space-between;gap:.3rem;margin-bottom:.4rem;font-family:var(--signfont);font-size:1.1rem}
.sp-agents{color:var(--agent);font-size:.95rem}
.sp-thread{padding:.5rem 0;border-top:1px dashed var(--line)}
.sp-muted{color:var(--muted);font-size:.92rem}
.sp-signin{display:flex;flex-wrap:wrap}
.sp-banner{position:fixed;top:0;left:0;right:0;z-index:50;display:flex;gap:.6rem;align-items:center;justify-content:center;flex-wrap:wrap;
  background:var(--light);padding:.3rem 1rem;font:600 1rem var(--signfont)}
.sp-banner .sp-btn{margin:0;min-height:36px}
"""

proc useSportelloStyle*(nb: var Nb) =
  ## Replace nimib's default theme (water.css and highlight.js from CDNs) with this page's own CSS.
  var root = ":root{"
  for (name, value) in tokens: root.add name & ":" & value & ";"
  root.add "}"
  nb.doc.context["stylesheet"] = %(search & fonts & "<style>" & root & css & "</style>")
  nb.doc.context["highlight"] = %""
  nb.doc.context["highlightJs"] = %""
  nb.doc.context["disableHighlightJs"] = %true
