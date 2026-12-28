The product plan was closed without merging: https://github.com/example/app/pull/7

> Too much for a first version.

The Gate 1 plan was closed. What next? (default: park)
- `replan`: the spec stands, make a new plan
- `park`: keep it for later
- `reject`: will not do it

Reply with one word and a short reason, then add the label `answered`.

```segoy
{"v": 1, "kind": "question", "idea": "I-20260101-1", "round": 1, "questions": [{"id": "q1", "text": "The Gate 1 plan was closed. What next?", "options": ["replan", "park", "reject"], "default": "park"}]}
```

```segoy
{"v": 1, "kind": "run", "skill": "segoy-gate-sync", "repo": "example/brain", "idea": "I-20260101-1", "started": "2026-01-09T08:01:00Z", "finished": "2026-01-09T08:02:00Z", "outcome": "asked", "next": "owner: answer q1 and add the label answered"}
```
