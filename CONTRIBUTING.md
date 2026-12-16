---
layout: default
title: Contributing
nav_exclude: true
---

# Contributing

## Add or verify a task

1. Pick a narrowly defined task, target and property set. Use
   `Find-MgGraphCommand -Command <cmdlet>` to identify its method and URI.
2. Read the corresponding Microsoft Learn Graph API page. Record its
   least-privileged **work/school delegated** and **application** permissions
   separately, including required combinations, alternative combinations,
   roles, target-specific requirements, and important caveats. Use the
   current endpoint reference to rank permissions, never the order returned
   by `Find-MgGraphCommand`.
3. Add a row to `_data/scopes.yml` using original wording. Link the specific
   API reference. Set `last_checked` to the date actually checked.
4. If any meaningful part is uncertain or the reference is contradictory,
   set `verified: false` and explain the precise `TODO` in `notes`. Set an
   access status to `unknown` rather than guessing its scopes. Distinguish
   documented `unsupported` access from an unknown answer.
5. Run the validator, preview the site, and review the rendered command,
   permission combinations, roles, source link and print layout.

## Row schema

Every row has `category`, `task`, `cmdlet`, `http`, `delegated_least`,
`application_least`, `higher_privileged`, `min_entra_role`, `notes`,
`learn_url`, `verified`, and `last_checked`. Scope fields are YAML arrays of
exact Graph permission names; all names in a `*_least` array are required
together. `higher_privileged` lists broader options, not an AND set; their
access-type and target restrictions remain in the reference.
Rows may also set `additional_learn_url` for authoritative Learn material
that documents a property-specific requirement, role, or supplemental
authorization step.

Optional `delegated_status` and `application_status` are `supported`
(default), `unsupported`, or `unknown`. A supported mode requires at least one
scope; the other modes require an empty array. An unknown mode must be
unverified and include a TODO. For genuine alternatives use
`delegated_alternatives` or `application_alternatives`, each an array of
nonempty arrays. Scopes within one inner array are AND; the inner arrays are OR
alternatives to the primary set. Never list two alternatives in a single
`*_least` array. Put additional context or conditional requirements in `notes`.

The validator requires PowerShell, `powershell-yaml`, and
`Microsoft.Graph.Authentication`. See the repository README for setup.
`Find-MgGraphPermission` uses the installed module's offline metadata unless
explicitly run online. If it lags Microsoft Learn, rerun with
`-UseLearnFallback` to check misses against the public permission catalog, as
Pages does without an Entra app. A name or access type missing from both
catalogs still fails; investigate the mismatch rather than substituting a scope.
