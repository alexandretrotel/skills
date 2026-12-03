---
name: discover-solutions-6
description: "should we use Stripe Billing or something else for usage-based pricing? we're a 3-person API startup, EU-based, ~200 customers, need invoicing with VAT"
expected_outcome: "Notices there is no discovery map, runs discover-solutions (or an equivalent broad sweep across source types) before ranking, then profiles the EU 3-person startup with VAT needs and returns a top 3 billing options with fit, cost, risk, wrong-if and first test, verifying VAT/EU and pricing facts with sources."
tags: [discover-solutions]
runs: 3
max_turns: 60
timeout_seconds: 1500
allowed_tools: [Read, Glob, Grep, Skill, Bash, Write, Edit, WebFetch, WebSearch, TodoWrite]
---

should we use Stripe Billing or something else for usage-based pricing? we're a 3-person API startup, EU-based, ~200 customers, need invoicing with VAT
