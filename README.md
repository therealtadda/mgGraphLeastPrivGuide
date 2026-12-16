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

## Display themes

Use the **Color theme** selector on any page to choose **Light**, **Dark**, or
**Follow your system**. The choice is saved in this browser only; system mode
updates when the operating system preference changes. A `scoutTheme=light` or
`scoutTheme=dark` URL parameter temporarily overrides the saved choice.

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

The Pages workflow can deploy without an Entra app. It checks the installed
SDK first, then uses `-UseLearnFallback` to check misses against the public
[Microsoft Graph permissions reference](https://learn.microsoft.com/en-us/graph/permissions-reference).
The fallback requires an exact name and access-type match, warns for each
match that the SDK missed, and fails if neither catalog recognizes a permission.
Schema and source-link checks still block deployment. The fallback checks
permission names and types, not whether an endpoint accepts a permission.

### Optional: configure live Graph validation with GitHub OIDC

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
   checks before deployment. The public Learn fallback is not used in live mode.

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

Under **Settings > Pages**, select **GitHub Actions** as the source. A push
to `main` or a manual run from `main` validates, builds, and deploys the site.
No Entra app or Azure secrets are required. `_config.yml` uses the project-site
base path `/mgGraphLeastPrivGuide`; change it if publishing from a differently
named repository or a custom-domain root.

Task entries live only in `_data/scopes.yml`. See [CONTRIBUTING.md](CONTRIBUTING.md)
for the schema and verification process.