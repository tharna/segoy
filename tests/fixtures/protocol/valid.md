Triage comment with questions.

```segoy
{"v": 1, "kind": "question", "idea": "I-20260101-1", "round": 1,
 "questions": [{"id": "q1", "text": "Which platform?", "options": ["web", "android"], "default": "android"}]}
```

```segoy
{"v": 1, "kind": "answer", "idea": "I-20260101-1", "round": 1, "answers": {"q1": "web"}, "command": "spec"}
```

```segoy
{"v": 1, "kind": "run", "skill": "triage", "repo": "example/brain", "idea": "I-20260101-1",
 "started": "2026-01-01T12:00:00Z", "finished": "2026-01-01T12:01:10Z", "outcome": "asked",
 "next": "owner: answer q1", "session": "https://claude.ai/code/session_example", "checks": {"pause": "pass"}}
```

````markdown
```segoy
{"this": "is a documentation example inside a four-backtick fence and is skipped"}
```
````

```segoy
{"v": 1, "kind": "spec", "idea": "I-20260101-1", "title": "Example idea", "target": "example-repo",
 "criteria": 4, "open_questions": 1, "private_blocks": 2}
```

```segoy
{"v": 1, "kind": "plan", "idea": "I-20260101-1", "summary": "Add an example list with fast entry.",
 "assumptions": [{"text": "Phone first", "confidence": "firm", "source": "owner-stated"},
                 {"text": "Plain markdown storage", "confidence": "likely", "source": "brain"}],
 "tasks": [{"id": "T1", "title": "Data model"}, {"id": "T2", "title": "Entry screen"}],
 "size": "S", "omitted_private": 2, "checks": {"leak-check": "pass"}}
```

```segoy
{"v": 1, "kind": "decision", "idea": "I-20260101-1", "gate": "spec", "outcome": "changed",
 "reason": "\"keep it offline only\""}
```

```segoy
{"v": 1, "kind": "impl", "idea": "I-20260101-1",
 "criteria": [{"id": "1", "text": "search finds matching notes", "evidence": "tests/test.sh: search case passed", "result": "pass"},
              {"id": "2", "text": "case-insensitive", "evidence": "notes.sh:42 uses grep -i", "result": "unclear"}],
 "deviations": [], "tests": {"command": "tests/test.sh", "result": "pass"}}
```

```segoy
{"v": 1, "kind": "review", "week": "2026-W01",
 "period": {"from": "2025-12-28T16:00:00Z", "to": "2026-01-04T16:00:00Z"},
 "proposals": [{"id": "p1", "text": "Ask platform questions first.", "target": "ways/public/principles.md", "source": "D-20260102-1"}],
 "filed": {"notes": 1, "decisions": 1, "stubs": 0, "state_fixes": 2},
 "stuck": ["I-20251201-1"], "stats": {"runs": 4}}
```

```segoy
{"v": 1, "kind": "run", "skill": "segoy-retro", "repo": "example/app", "idea": "I-20260101-1", "started": "2026-01-02T06:40:00Z",
 "finished": "2026-01-02T06:44:00Z", "outcome": "ok", "next": "owner: review and merge", "trigger": "catch-up"}
```

```segoy
{"v": 1, "kind": "product", "idea": "I-20260101-1", "name": "Example list", "summary": "A shared list that is quick to add to.",
 "points": 5, "open_questions": 1,
 "assumptions": [{"text": "Used mostly on a phone", "confidence": "likely", "source": "brain"}],
 "omitted_private": 2, "checks": {"leak-check": "pass"}}
```

```segoy
{"v": 1, "kind": "report", "idea": "I-20260101-1", "finished": ["Lists can be shared", "Entry works offline"],
 "version": "0.2.0", "final": false, "proposals": ["Ask about offline use before the plan"]}
```
