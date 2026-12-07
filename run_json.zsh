#!/bin/zsh
node /Users/jjmarte/Documents/wicked/result_node.js --result 2>/dev/null | python3 -c '
import sys,json
text=sys.stdin.read()
dec=json.JSONDecoder()
objs=[]
i=0
while True:
    idx=text.find("{", i)
    if idx<0: break
    try:
        obj,end=dec.raw_decode(text[idx:])
        objs.append(obj)
        i=idx+end
    except Exception:
        i=idx+1
if objs:
    print("=== VALID JSON ===")
    print(json.dumps(objs[-1], indent=2))
else:
    print("NO JSON FOUND")
'
