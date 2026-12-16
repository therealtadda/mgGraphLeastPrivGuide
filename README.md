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

Microsoft.Graph.Authentication 2.42.0 does not include 22 permission/access-type
pairs that Microsoft Learn currently documents. Do not replace documented scopes
to work around this difference. The Pages workflow prefers a live Graph
permission catalog using GitHub OIDC. Until that is configured, it runs the
strict offline check and deliberately fails if its local catalog is stale.

### Configure credential-free GitHub OIDC validation

1. In Microsoft Entra, register an app for this repository and add a federated
   credential with issuer `https://token.actions.githubusercontent.com`,
   subject `repo:therealtadda/mgGraphLeastPrivGuide:ref:refs/heads/main`, and
   audience `api://AzureADTokenExchange`. No client secret or Azure subscription
   is needed.
2. Add the Microsoft Graph **application** permission `Application.Read.All`
   to this app registration and have an administrator grant tenant consent.
   This is used only to read the Microsoft Graph service principal's current
   permission catalog.
3. Add repository Actions secrets named `AZURE_CLIENT_ID` (the app's
   application/client ID) and `AZURE_TENANT_ID` (the tenant ID). Do not put
   credentials in the workflow or share them in an issue or pull request.
4. Run the workflow from `main`. With these secrets present it signs in with
   GitHub OIDC, refreshes the Graph catalog, and runs the same exact-match
   checks before deployment. Without these secrets, the offline validation
   remains strict and reports the stale-catalog mismatch.

The local `-Online` option also requires an already authorized Graph context:

```powershell
Connect-MgGraph -Scopes 'Application.Read.All' -ContextScope Process -NoWelcome
.\scripts\Test-ScopeData.ps1 -Online
Disconnect-MgGraph
```

The catalog refresh reads Microsoft's Graph service principal via the
[list service principals API](https://learn.microsoft.com/en-us/graph/api/serviceprincipal-list).
This command does not grant application permissions.

## Publish with GitHub Pages

The repository is configured to use the Pages workflow. A push to `main` or
a manual run from `main` validates, builds, and deploys the site. The initial
deployment waits for strict scope validation to pass. `_config.yml` uses the project-site base path
`/mgGraphLeastPrivGuide`; change it if publishing from a differently named
repository or a custom-domain root.

Task entries live only in `_data/scopes.yml`. See [CONTRIBUTING.md](CONTRIBUTING.md)
for the schema and verification process.