---
description: "Run the full PM / plan / QA / build / review workflow for multi-phase work"
argument-hint: "[what you want built]"
disable-model-invocation: true
---

# Workflow

Run this only when the user types `/workflow`. Multi-phase work earns it; a question, a typo fix or a single-file edit does not.

Every agent name below is a real registered `subagent_type`. Do not invent roles — resolution is strict and an unknown name fails outright with `Agent type '<name>' not found`.

## Steps

1. **Requirements.** Spawn `product-manager` to assess complexity and reformulate the request. If the request is simple, skip to step 2. If it is complex and the requirements are genuinely unclear, stop and ask the user to run `/grill-me` themselves — `grill-me` sets `disable-model-invocation`, so no agent can launch it and there is no workaround. For a complex request with clear requirements, write a Product Requirements Document from `~/.claude/templates/ProductRequirementsDocument.md`.
2. **Plan.** Spawn `Plan` to analyse the context and break the implementation into phases. Save the plan to `~/.claude/plans/` using `~/.claude/templates/PLAN.md`. Show the plan to the user and wait for approval before step 3.
3. **Review the plan.** Spawn `plan-evaluator` to assess feasibility, completeness, standards compliance, risk, security and modularity. On NEEDS WORK, revise and re-evaluate before proceeding.
4. **Build.** Spawn `general-purpose` to execute the approved plan. It asks the user before modifying any file.
5. **Review the build.** Spawn `build-evaluator`, which uses the `code-reviewer` skill. On NEEDS WORK, address the findings before proceeding. For end-to-end evaluation spawn `e2e-evaluator`, which runs `/sanity-check` and summarises plan, build and test results against the product requirements.
6. **Close.** On PASS, update the corresponding `README.md` and run the `journal` skill.

## Registered agents

`product-manager`, `Plan`, `plan-evaluator`, `build-evaluator`, `e2e-evaluator`, `design-thinking-facilitator`, `general-purpose`, `Explore`. There is no supervisor, architect, developer or QA agent.
