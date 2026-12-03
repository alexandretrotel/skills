#!/usr/bin/env bash
set -e
mk(){ cat > "$1" <<J
{"schemaVersion":1,"costUsd":4.1,"partial":false,
 "aggregates":{"casesTotal":2,"casesPassed":0,"overallScore":$2,"meanDelta":0.1},
 "cases":[
  {"name":"summarize-content-1","aggregates":{"score":$3,"scoreWithout":0.5,"delta":0.1},"arms":{"with":[{"score":$3},{"score":$3}],"without":[{"score":0.5},{"score":0.5}]}},
  {"name":"summarize-content-2","aggregates":{"score":$4,"scoreWithout":0.55,"delta":0.1},"arms":{"with":[{"score":$4},{"score":$4}],"without":[{"score":0.55},{"score":0.55}]}}
 ]}
J
}
mk before.json 0.62 0.60 0.64
mk after.json 0.65 0.64 0.66
