## The survey's data: self-hostable shorteners and pastebins, read from their READMEs and
## source on 4 Dec 2026 ("last commit" is the default branch's, from a clone that day).

type Tool* = tuple
  name, does, stack, api, abuse, last: string

const
  shorteners*: seq[Tool] = @[
    ("[YOURLS](https://github.com/YOURLS/YOURLS)", "short links", "PHP, MySQL",
     "token-signed API", "private admin by default; plugins", "2026-11-29"),
    ("[Shlink](https://github.com/shlinkio/shlink)", "short links", "PHP; MySQL, Postgres or SQLite",
     "REST, keys made on the CLI", "keys only; visit tracking", "2026-11-22"),
    ("[Kutt](https://github.com/thedevs-network/kutt)", "short links", "Node; SQLite, Postgres or MySQL",
     "per-user API key", "anonymous links and sign-up off by default; rate limit; report e-mail", "2026-10-19"),
    ("[Chhoto URL](https://github.com/SinTan1729/chhoto-url)", "short links", "Rust (Actix), SQLite, <6 MB image",
     "API key", "public mode with forced expiry; list/delete need the password", "2026-11-30"),
    ("[redir](https://github.com/changkun/redir)", "short links, Go vanity imports", "Go",
     "admin UI", "owner only", "2026-11-09"),
    ("[Dub](https://github.com/dubinc/dub)", "links platform (the SaaS dub.co)", "Next.js, Postgres, Redis…",
     "workspace API keys", "a whole trust-and-safety stack: too big to self-host for one person", "2026-12-03"),
    ("[worker-links](https://github.com/Erisa/worker-links)", "short links", "Cloudflare Worker + KV",
     "one shared secret in `Authorization`", "owner only", "2026-08-09"),
    ("[Url-Shorten-Worker](https://github.com/xyTom/Url-Shorten-Worker)", "short links + paste", "Cloudflare Worker + KV",
     "web form", "CAPTCHA on create; 10 MiB paste cap", "2026-11-19")]

  pastebins*: seq[Tool] = @[
    ("[pasty](https://github.com/lus/pasty)", "paste", "Go; file, Postgres, Mongo or S3",
     "JSON API, per-paste modification token", "30 writes/min, 50,000-char cap, auto-delete, report webhook", "2026-02-09"),
    ("[rustypaste](https://github.com/orhun/rustypaste)", "paste, files, short links", "Rust, files on disk",
     "auth tokens; separate delete tokens", "expiry, one-shot links, size cap", "2026-12-03"),
    ("[MicroBin](https://github.com/szabodanika/microbin)", "paste, files, short links", "Rust; SQLite or JSON",
     "web form, curl", "private/expiring uploads, encryption", "2026-09-08"),
    ("[PrivateBin](https://github.com/PrivateBin/PrivateBin)", "paste, encrypted in the browser", "PHP",
     "JSON API", "server never sees the text; burn after reading; expiry", "2026-12-03"),
    ("[0x0](https://git.0x0.st/mia/0x0)", "files + short links (0x0.st)", "Python (Flask)",
     "`curl -F`", "size cap, MIME and IP blocklists, optional NSFW model, size-based retention", "(not reachable)"),
    ("[fiche](https://github.com/solusipse/fiche)", "paste over netcat (termbin.com)", "C",
     "`nc host 9999`", "buffer-size cap, slug size", "2018-12-20")]
