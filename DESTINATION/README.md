# Destinations — System Alias Routing

A SEGW service does not name its backend. The hub picks a system alias for each request, and
the alias names the RFC destination. This chapter covers how the alias is chosen: several
aliases for one service, the default alias, the origin segment `;o=` in the URL, and multiple
origin composition (`;mo`). It also compares the two ways to log on to the backend, a trusted
RFC destination and a technical user. How the DPC reads the destination is shown in
[`Destination.abap`](Destination.abap); defining and assigning an alias is described in
[`../ADMINISTRATION/README.md`](../ADMINISTRATION/README.md).

## Several aliases for one service

One service can have several alias assignments. The assignment can name a user role or a host
name, and an empty field means all roles or all host names
([Assigning SAP System Alias to OData Service](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/9d/f4ff5082d2793ee10000000a423f68/content.htm)):

- A role in the assignment only groups users. It needs no special authorization.
- A user without a special role is routed to the alias that has no role.
- If several aliases match the user, the one marked as default wins. If none or more than one
  of them is marked as default, the request ends with an error.

The IMG activity is *SAP NetWeaver > SAP Gateway > OData Channel > Administration > General
Settings > Assign SAP System Aliases to OData Service*; `/IWFND/MAINT_SERVICE` opens it from
the *System Aliases* area.

> 💡 **Mark exactly one default.** With several assignments and no default, or two of them,
> routing fails for every user who matches more than one alias.

The assignment is not part of the service's transport. Repeat it in each system after the
service is transported
([Configuring the System Alias for your Service](https://help.sap.com/saphelp_gateway20sp12/helpdata/en/46/bf1c1543eb406dbeece15d05d5582b/content.htm)).

## Route to one alias in the URL: `;o=`

The origin segment parameter `o` names the alias in the URL
([System ID in Origin Segment Parameter](https://help.sap.com/saphelp_gateway20sp12/helpdata/en/30/652153d12de50be10000000a441470/content.htm)).
It accepts an alias name or a system ID with a client:

```
/sap/opu/odata/sap/ZSM_SRV;o=<alias>/HeaderSet
/sap/opu/odata/sap/ZSM_SRV;o=sid(<SID>.<client>)/HeaderSet
```

As the page describes it, Gateway takes the aliases assigned to the user for this service and
first looks for an alias with the given name. Otherwise it looks for an alias whose system ID
and client match, and raises an error if it finds none. So every alias needs its system ID
and client maintained.

Without `;o=`, the assignment rules above decide. The enhancement spot
`/IWFND/ES_MGW_DEST_FINDER` can change or extend that routing in code
([Dynamic System Alias Calculation Via /IWFND/ES_MGW_DEST_FINDER](https://help.sap.com/saphelp_gateway20sp12/helpdata/en/5b/3391526aa6224fe10000000a445394/content.htm)).

> 🔐 **The URL does not authorize.** `;o=` only selects among the aliases already assigned to
> the user for the service. The backend still checks the user's business authorization (GW
> Rules 7.1, 10.2).

> 📝 **No `sap-system` parameter found.** No SAP Help page found for this chapter documents a
> `sap-system` URL parameter for a Gateway OData service; the documented routing parameter is
> `o`. **[verify: routing parameters of your launchpad or Web Dispatcher setup]**

## Read from several backends: multiple origin composition

Multiple origin composition (MOC) lets one service collect data from several backend systems.
The client adds the segment parameter `mo` to the service name
([Multiple Origin Composition](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/bc/f72651c294256ee10000000a445394/content.htm)):

```
/sap/opu/odata/sap/ZSM_SRV;mo/HeaderSet
```

From the same page:

- In MOC mode the service has an extra origin property in every entity, so each row says which
  system it came from. The page spells it `SAP_Origin` **[verify: the property name in the
  `$metadata` of your release]**.
- Without `;mo`, the service uses the default system.
- In `/IWFND/MAINT_SERVICE` an alias assignment has a *Metadata* flag; in MOC mode it names the
  backend from which the metadata is read.

> ⚠️ **MOC is a different service shape.** The extra origin property changes the entity. A
> consumer built for the plain service does not expect it, so plan MOC as its own consumption
> path, not as a switch on an existing one.

## Local alias: `NONE`

For an alias with *Local SAP GW* named `LOCAL`, the RFC destination is usually `NONE`
([Creating an SAP System Alias](https://help.sap.com/saphelp_gateway20sp12/helpdata/en/a7/032722533541109b77a34bb23c6978/content.htm)).
The DPC then calls the function module without `DESTINATION`; Example 2 of
[`Destination.abap`](Destination.abap) makes that branch (GW Rule 10.1).

## Trusted RFC or technical user

The alias points at an RFC destination, and the destination decides who logs on to the
backend. This is configuration, not code: the DPC does not change.

**Trusted RFC with the current user.** SAP Help describes the hub-to-backend destination as
type 3, with *Current User* and *Trust Relationship* switched on
([Creating an RFC Destination for SAP Gateway Hub to SAP System](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/50/f72651c294256ee10000000a445394/content.htm)).
The backend is the trusting system and the hub the trusted one; the trust is defined in the
backend, and end users need the trusted-RFC authorization `S_RFCACL` there
([Defining Trust for SAP Systems](https://help.sap.com/saphelp_gateway20sp12/helpdata/en/46/17f2532ab9471aa450906fbf62fef7/content.htm)).
The backend sees the caller's own user.

**Technical user.** A destination with stored logon data runs every call as the same user. No
SAP Help page found for this chapter describes this setup for Gateway.

| | Trusted RFC, current user | Technical user |
|---|---|---|
| User in the backend | The caller | One user for all callers |
| Business authorization | Checked in the backend for the caller (ABAPGuide Rule 8.10) | Must be checked in the calling system before the call (GW Rule 7.1) |
| Backend change documents and logs | Name the caller | Name the technical user |
| Setup | Trust between the systems, `S_RFCACL` for the users | Stored credentials in the destination |

> 🔐 **Trust passes the identity, not the authorization.** A trusted destination only tells the
> backend who the caller is. The called function module still checks what the caller may do
> (GW Rule 10.2).

## Related

- [`Destination.abap`](Destination.abap) — reading the destination of the service's alias in the DPC
- [`../ADMINISTRATION/README.md`](../ADMINISTRATION/README.md) — defining and assigning a system alias
- [`../TROUBLESHOOTING/README.md`](../TROUBLESHOOTING/README.md) — error logs and traces when routing fails
- [`../docs/Gateway-Development-Rules.md`](../docs/Gateway-Development-Rules.md) — Rules 2.7, 10.1 and 10.2
