# Microsoft Graph PowerShell – Least-Privilege Scopes Cheat Sheet

A searchable, printable static reference connecting administrative tasks to
Microsoft Graph PowerShell cmdlets, endpoint documentation, delegated and
application permissions, and Entra role requirements. Verify permissions
before consenting: target type, roles, resource access, licensing and API
behavior can change. Rows marked **Needs verification** include unresolved
questions and must not be used as permission recommendations.

## Local preview

Install Ruby and Bundler, then from the repository root run:

```powershell
bundle install
bundle exec jekyll serve --baseurl /mgGraphLeastPrivGuide
```

Open the address printed by Jekyll, including `/mgGraphLeastPrivGuide/`. The
GitHub Pages gem provides Jekyll and the remote-theme plugin. Network access is
needed to fetch the theme. Use `bundle exec jekyll build --baseurl
/mgGraphLeastPrivGuide` to generate `_site`.

## Validate scope data

```powershell
Install-Module powershell-yaml -Scope CurrentUser
Install-Module Microsoft.Graph.Authentication -Scope CurrentUser
.\scripts\Test-ScopeData.ps1
```

The validator uses `Find-MgGraphPermission -ExactMatch` and the installed
module's offline metadata; sign-in is not required. New permissions can appear
in Microsoft Learn before the installed module recognizes them. Update the
module and investigate any remaining mismatch; validation deliberately fails
on unknown permission names instead of guessing. Unverified or stale rows
produce warnings.

As of 2026-12-16, module version 2.42.0 does not recognize several permissions
listed in current Microsoft Learn tables, including `User.Create` and
`LicenseAssignment.Read.All`. Consequently, the strict validator and deployment
workflow fail with that catalog; do not replace documented scopes merely to
make the check pass.

With an approved Graph connection, refresh the live catalog before running the
same exact-match checks:

```powershell
Connect-MgGraph -Scopes 'Application.Read.All' -ContextScope Process -NoWelcome
.\scripts\Test-ScopeData.ps1 -Online
Disconnect-MgGraph
```

The catalog refresh reads Microsoft's Graph service principal via the
[list service principals API](https://learn.microsoft.com/en-us/graph/api/serviceprincipal-list).
This command does not grant application permissions. Use an already authorized
connection where possible; the Pages workflow remains credential-free.

## Publish with GitHub Pages

In the repository, open **Settings > Pages** and select **GitHub Actions** as
the source. A push to `main` or a manual run of the Pages workflow validates,
builds, and deploys the site. `_config.yml` uses the project-site base path
`/mgGraphLeastPrivGuide`; change it if publishing from a differently named
repository or a custom-domain root.

Task entries live only in `_data/scopes.yml`. See [CONTRIBUTING.md](CONTRIBUTING.md)
for the schema and verification process.