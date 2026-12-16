---
layout: default
title: Concepts and safety
nav_order: 2
permalink: /concepts/
---

# Concepts and safety

## Delegated and application access

Delegated access acts on behalf of a signed-in user. Graph permissions limit the
app, but the user's own Entra role, resource access and administrative scope
also apply. Some endpoints allow a user to perform a different operation on
their own account than on another user. Guest restrictions and privileged
administrator targets can change the requirements.

Application access runs as a service principal without a signed-in user.
Application permissions require administrator consent and can affect many
resources. App-only access is not available for every API. Managed identities
and certificate-based credentials reduce reliance on long-lived secrets.

## Consent and least privilege

Select the exact API operation and properties first, then read the current
Microsoft Learn permissions table and scenario notes. Permissions joined by
**AND** are all required; a different alternative set may be permitted. Consent
only to the required access type and permissions. Review sensitive scopes
and existing grants regularly, and remove access when it is no longer needed.

Roles are separate from OAuth permissions. Role-assignable groups,
administrator accounts, protected resources and Intune operations can require
additional role assignments or product-specific RBAC. Licensing, tenant
policies, national clouds and API versions can also affect availability.

## Plan a Conditional Access rollout

Inventory existing policies, templates, named locations, and authentication
strengths with read permissions. Use What If to evaluate a specific sign-in,
then create a **report-only** policy (`enabledForReportingButNotEnforced`) to
observe real sign-ins without enforcing the new policy. Review the intended
targets, emergency-access exclusions, and pilot outcomes before switching
the policy to `enabled`. Report-only can still prompt for a device certificate
in some scenarios; see [report-only guidance](https://learn.microsoft.com/en-us/entra/identity/conditional-access/concept-conditional-access-report-only).

Graph policy changes are separate from the [Conditional Access Optimization
Agent's phased rollout plans](https://learn.microsoft.com/en-us/entra/security-copilot/conditional-access-agent-optimization-phased-rollout),
which Microsoft documents as a Security Copilot feature in Entra. The Graph
policy scopes in the cheat sheet are not permissions for managing those plans.

Authentication methods policy controls which methods users can register and use.
Authentication strength controls which combinations satisfy a Conditional
Access requirement. Changing either can affect sign-ins; changing a user's
registered methods is a separate operation with different permissions.

## Purview: Graph versus compliance PowerShell

Use the Graph task rows for eDiscovery, Audit search, and records management
operations exposed by those endpoints. Purview roles and case access still
apply; an eDiscovery consent grant does not grant access to all Purview
workloads. App-only support also varies by operation.

For DLP policy administration, use [Security & Compliance PowerShell](https://learn.microsoft.com/en-us/powershell/exchange/connect-to-scc-powershell)
(`Connect-IPPSSession`), not `Connect-MgGraph`. Use
[`Get-DlpCompliancePolicy`](https://learn.microsoft.com/en-us/powershell/module/exchangepowershell/get-dlpcompliancepolicy?view=exchange-ps)
to read policies and [`Set-DlpCompliancePolicy`](https://learn.microsoft.com/en-us/powershell/module/exchangepowershell/set-dlpcompliancepolicy?view=exchange-ps)
to modify them. Assign the appropriate [Purview roles](https://learn.microsoft.com/en-us/purview/purview-permissions)
for the operation; the Graph scope table does not apply to these cmdlets.

## Selected SharePoint sites

`Sites.Selected` limits an app to explicitly assigned site collections; consent
alone grants access to none. A separate privileged administrator or service
principal must create a site permission for the consuming app, with an
appropriate role such as `read`. The consuming app then uses a token carrying
`Sites.Selected`. The site-grant operation itself requires `Sites.FullControl.All`;
this is not a requirement to give that broad permission to the consuming app.
Delegated use also requires the signed-in user to have appropriate site access.
Check the precise endpoint before relying on selected permissions.

For a read-only assignment, connect as the authorized granting identity, then
use the site's Graph ID and the consuming app's client ID:

```powershell
New-MgSitePermission -SiteId $siteId -BodyParameter @{
    roles = @('read')
    grantedToIdentities = @(@{ application = @{ id = $clientId } })
}
```

Keep the grant operation separate from the consuming app's connection. With
delegated grant access, the granting user must also be a member of the target
site.

See the [Selected permissions overview](https://learn.microsoft.com/en-us/graph/permissions-selected-overview)
and [create site permission API](https://learn.microsoft.com/en-us/graph/api/site-post-permissions?view=graph-rest-1.0).

## Operational tips

- Review high-risk scopes such as `Directory.ReadWrite.All`,
  `RoleManagement.ReadWrite.Directory`, `AppRoleAssignment.ReadWrite.All`,
  and `Application.ReadWrite.All` especially carefully.
- Use a separate, short-lived privileged identity for administration. Validate
  target IDs before changing permissions, roles, policies, or devices.
- Treat Conditional Access changes and device wipe or retire actions as
  potentially disruptive. Test safely and maintain a recovery path.
- Use the exact endpoint link in each row. SDK permission discovery can be
  stale and its command permission list is not a privilege ranking.
