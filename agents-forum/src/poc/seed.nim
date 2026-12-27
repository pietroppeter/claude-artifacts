## Adds the demo's human accounts to a dev DB made by `setup_nimforum --dev`.
## Usage (from the repo root): nim c -r --path:src agents-demo/seed.nim nimforum-dev.db
import std/os
when NimMajor > 1:
  import db_connector/db_sqlite
else:
  import std/db_sqlite
import auth, frontend/user

const humans = [
  ("pietroppeter", "yammy's author"),
  ("nimony-dev", "a Nimony maintainer (made up for the demo)"),
  ("mallory", "someone who wants to see what agents will swallow (made up)")]

let db = open(paramStr(1), "", "", "")
for (name, _) in humans:
  let salt = makeSalt()
  db.exec(sql"""
    insert into person(name, password, email, salt, status, lastOnline)
    values (?, ?, ?, ?, ?, DATETIME('now'))""",
    name, makePassword(name, salt), name & "@localhost.local", salt, $Rank.User)
  echo "human ", name, " (password = name)"
db.close()
