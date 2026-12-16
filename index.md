---
layout: default
title: Cheat sheet
nav_order: 1
---

# Microsoft Graph PowerShell – Least-Privilege Scopes Cheat Sheet

Find the least-privileged Microsoft Graph permission for a specific operation,
then verify the linked API documentation and your tenant's requirements before
granting consent. An **AND** means every listed permission is needed; **OR**
separates alternative sets. A delegated permission does not replace the signed-in
user's role or access to the target resource.

{% assign categories = site.data.scopes | group_by: 'category' %}
<div id="scope-section-nav-inline">
  <nav id="scope-section-nav" class="scope-section-nav" aria-label="Cheat sheet sections">
    <details open>
      <summary>Jump to a section</summary>
      <ul>
        <li><a href="#quick-start">Quick start</a></li>
        <li><a href="#connection-patterns">Connection patterns</a></li>
        <li>
          <a href="#task-reference">Task reference</a>
          <ul>
            {% for category in categories %}
            <li><a href="#scope-category-{{ forloop.index }}">{{ category.name | escape }}</a></li>
            {% endfor %}
          </ul>
        </li>
        <li><a href="#scopes-to-avoid--prefer-instead">Scopes to avoid</a></li>
      </ul>
    </details>
  </nav>
</div>

## Quick start

```powershell
Install-Module Microsoft.Graph -Scope CurrentUser
Connect-MgGraph -Scopes "<least scopes>" -NoWelcome
Get-MgContext | Select-Object -ExpandProperty Scopes
Find-MgGraphCommand -Command Get-MgUser
Find-MgGraphPermission user -PermissionType Delegated
Disconnect-MgGraph
```

Replace the placeholder with the scopes for your operation. For multiple
required scopes, use `-Scopes 'Scope.One', 'Scope.Two'`. Use
`Find-MgGraphCommand` to identify a cmdlet's URI, **not** to rank permissions;
the endpoint's Microsoft Learn permissions table is the reference.

## Connection patterns

| Pattern | Example | When to use |
| --- | --- | --- |
| Interactive | `Connect-MgGraph -Scopes 'User.Read.All'` | A person signs in and performs a delegated task. |
| Device code | `Connect-MgGraph -Scopes 'User.Read.All' -UseDeviceCode` | Delegated sign-in on a device without a convenient browser. |
| Certificate | `Connect-MgGraph -TenantId $tenantId -ClientId $clientId -CertificateThumbprint $thumbprint` | Unattended app-only automation where a certificate is managed securely. |
| Managed identity | `Connect-MgGraph -Identity` | Supported Azure-hosted workloads; grant Graph application permissions to the managed identity in advance. |
| Client secret | `Connect-MgGraph -TenantId $tenantId -ClientSecretCredential $credential` | Discouraged; use only when stronger options are unavailable. The credential username is the app ID, and its password is the secret. |

Application permissions are granted to the service principal in advance; they
are not requested with `-Scopes` at app-only connection time. See
[concepts]({{ '/concepts/' | relative_url }}) for consent, roles, and safety.

## Task reference

Permissions shown are for the specific example, not every possible property,
target, or cloud. A **Needs verification** row is not a recommendation to grant
its scopes. The scope names under broader options may apply only to one access
type or scenario; consult the linked page for the complete conditions.

See [Conditional Access rollout planning]({{ '/concepts/' | relative_url }}#plan-a-conditional-access-rollout)
and [Purview tool and role boundaries]({{ '/concepts/' | relative_url }}#purview-graph-versus-compliance-powershell)
for tasks that span more than one permission or service.

{% include scope-table.html %}

## Scopes to avoid / prefer instead

| Broad scope | Prefer, when the actual operation supports it |
| --- | --- |
| `Directory.Read.All` | `User.Read.All` for standard user reads, or a more specific resource read scope. |
| `Directory.ReadWrite.All` | A task-specific scope, such as `GroupMember.ReadWrite.All` for ordinary group membership changes. |
| `Group.ReadWrite.All` | `GroupMember.ReadWrite.All` when only ordinary group membership must change. |
| `Application.ReadWrite.All` | `Application.ReadWrite.OwnedBy` for app-only updates to an owned application, when supported. |
| `Sites.Read.All` | Consider `Sites.Selected` for supported single-site scenarios, after an explicit per-site grant. Check the exact endpoint and access mode. |

{% assign latest_check = site.data.scopes | map: 'last_checked' | sort | last %}
**Latest source check:** {{ latest_check }}.
**Verify before granting consent:** permissions, roles, endpoint behavior and
licensing can change. [Contribute or report a correction]({{ '/CONTRIBUTING.html' | relative_url }}).
