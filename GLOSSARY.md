# Agentic Rails Pack

Portable library of agent-executable Ruby and Ruby on Rails skills, implementation patterns, evaluation fixtures, and contract validators.

## Language

**Domain Skill**:
An active skill that owns a Ruby, Rails, or trading engineering boundary along with its change contract and verification rules.
_Avoid_: Guide, module, handbook

**Seam Skill**:
A skill that owns the integration boundary between Rails and an external companion pack such as Node or React.
_Avoid_: Bridge skill, glue skill

**Companion Pack**:
An external technology skill pack declared in cross-pack contracts that owns non-Ruby domains.
_Avoid_: Sibling repo, plugin pack

**Retired Skill**:
A previously published skill identifier consolidated within this pack and retained in `retired_skills` with its replacement target so existing references resolve safely without remaining active.
_Avoid_: Deleted skill, dead skill

**Relocated Skill**:
A previously published skill identifier moved to an external Companion Pack and recorded in `relocated_skills` so installers guide upgrading consumers to the owning pack.
_Avoid_: Retired skill, moved skill

**Pattern Floor**:
The minimum Ruby or Rails version declared on an implementation pattern when its code relies on an API introduced in that release.
_Avoid_: Version tag, compatibility comment

**Drift Record**:
A source-backed registry entry declaring either a removed/deprecated API or an introduced Ruby or Rails API version floor against official release notes.
_Avoid_: Lint rule, deprecation note

**Plain-Ruby Fixture**:
An evaluation fixture that verifies guidance using plain-Ruby test doubles without booting a Rails application.
_Avoid_: Mock fixture, stub fixture

**Real-Rails Fixture**:
An evaluation fixture that boots an actual Rails application with its own lockfile to verify framework, database, and middleware behavior end to end.
_Avoid_: Full fixture, integration app

**Kit-Governed Repository**:
A consuming repository containing an active SDLC kit state directory whose specifications and task lifecycle are owned by `agentic-sdlc-kit` rather than local scratchpad trackers.
_Avoid_: Managed repo, kit repo
