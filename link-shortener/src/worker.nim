## A sketch of link.pietroppeter.xyz as a Cloudflare Worker written in Nim (`nim js`).
## Not deployed: it compiles, and shows how little there is around linkcore.nim. Bindings
## (wrangler.toml): a KV namespace LINKS, a rate limiter WRITES ({limit 10, period 60}), and a
## secret OWNER_TOKEN. Build: `nim js -d:release -o:worker.js worker.nim`, then append
## `export default { fetch: handle }` to make it an ES module.
import std/[asyncjs, jsffi, strutils]
import linkcore

type
  Request = JsObject
  Env = JsObject

proc newResponse(body: cstring; init: JsObject): JsObject {.importjs: "new Response(#, #)".}
proc newHeaders(): JsObject {.importjs: "new Headers()".}
proc text(r: Request): Future[cstring] {.importjs: "#.text()".}
proc kvGet(env: Env; key: cstring): Future[JsObject] {.importjs: "#.LINKS.get(#)".}
proc kvPut(env: Env; key, value: cstring; opts: JsObject) {.importjs: "#.LINKS.put(#, #, #)".}
proc limitOk(env: Env; key: cstring): Future[bool] {.importjs: "#.WRITES.limit({key: #}).then(r => r.success)".}
proc header(r: Request; name: cstring): cstring {.importjs: "(#.headers.get(#) || '')".}
proc pathOf(r: Request): cstring {.importjs: "new URL(#.url).pathname".}

proc answer(status: int; body: string; headers: seq[(string, string)] = @[]): JsObject =
  let h = newHeaders()
  for (k, v) in headers: h.set(k.cstring, v.cstring)
  newResponse(body.cstring, js{status: status, headers: h})

proc handle(req: Request; env: Env): Future[JsObject] {.async, exportc.} =
  let parts = ($pathOf(req)).strip(chars = {'/'}).split('/')   # "/b/Xk3f9QaZ" -> b, Xk3f9QaZ
  let meth = $req.`method`.to(cstring)
  if parts.len != 2 or parts[0] notin ["s", "b", "e"]:
    return answer(404, "not here")
  let kind = parseEnum[Kind](parts[0])
  if meth == "GET":
    if not isId(parts[1]): return answer(404, "no such id")
    let v = await kvGet(env, cstring(parts[0] & "/" & parts[1]))
    if v.isNull: return answer(404, "no such id (or it expired)")
    if kind == kLink:
      return answer(301, "", @{"Location": $v.to(cstring)} & readHeaders(kind))
    return answer(200, $v.to(cstring), readHeaders(kind))
  if meth == "POST" and parts[1] == "new":
    let body = $(await text(req))
    let caller = Caller(
      ownerToken: $header(req, "Authorization") == "Bearer " & $env.OWNER_TOKEN.to(cstring),
      origin: $header(req, "Origin"),
      withinRate: await limitOk(env, header(req, "CF-Connecting-IP")))
    let v = checkCreate(kind, body.len, caller, target = body)
    if not v.ok: return answer(v.status, v.why)
    let id = newId()
    let opts = if v.ttlDays > 0: js{expirationTtl: v.ttlDays * 86400} else: js{}
    kvPut(env, cstring(parts[0] & "/" & id), body.cstring, opts)
    return answer(201, "https://link.pietroppeter.xyz/" & parts[0] & "/" & id,
                  @{"Access-Control-Allow-Origin": "*"})
  return answer(405, "GET or POST")
