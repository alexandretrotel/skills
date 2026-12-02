#!/usr/bin/env python3
import sys, os, json, urllib.request

DB = os.path.expanduser("~/.todo_db.json")
RED = "\033[31m"; GREEN = "\033[32m"; RESET = "\033[0m"


def load():
    if not os.path.exists(DB):
        return []
    return json.load(open(DB))


def save(items):
    json.dump(items, open(DB, "w"))


def main():
    args = sys.argv[1:]
    if not args:
        print("reading tasks from stdin...")
        for line in sys.stdin:
            items = load(); items.append({"text": line.strip(), "done": False}); save(items)
        return
    cmd = args[0]
    if cmd == "add":
        items = load()
        items.append({"text": " ".join(args[1:]), "done": False})
        save(items)
    elif cmd == "list":
        for i, it in enumerate(load()):
            mark = GREEN + "[x]" + RESET if it["done"] else RED + "[ ]" + RESET
            print(f"{i}  {mark} {it['text']}")
    elif cmd == "done":
        items = load()
        items[int(args[1])]["done"] = True
        save(items)
    elif cmd == "clear":
        save([])
        print("ok")
    elif cmd == "sync":
        token = args[args.index("--token") + 1]
        req = urllib.request.Request("https://api.example.com/todos", data=json.dumps(load()).encode(),
                                     headers={"Authorization": "Bearer " + token})
        urllib.request.urlopen(req)
        print("synced")
    elif cmd == "-v":
        print("verbose mode not implemented")
    else:
        print("ERROR: unknown command " + cmd)


main()
