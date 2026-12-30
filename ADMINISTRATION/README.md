# Administration — Around a SEGW Service

Generating the runtime artefacts in SEGW does not make a service callable. Someone still has to
register it on the Gateway system, point it at the right backend, switch on its ICF node, clear
caches after a model change and move the registration through the landscape. This chapter lists
those tasks in the order they usually come up. It describes where each task is done; the coding
rules stay in [`../docs/Gateway-Development-Rules.md`](../docs/Gateway-Development-Rules.md).

> ⚠️ **VERSION-DEPENDENT: menu paths and IMG nodes.** The paths below are taken from SAP Help
> pages for SAP Gateway 2.0 SP12 and SAP NetWeaver 7.5, each linked in its section. Newer
> releases can rename or move nodes; check the IMG of your own system.

## Deployment: hub and embedded

SAP describes two main deployment options
([Deployment Options](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/66/52a8a206fd438db71d0e5e658c703a/content.htm)):

| Option | Where the service is registered | What the system alias points to |
|---|---|---|
| Hub deployment | On a separate SAP Gateway hub system | The backend system, through an RFC destination |
| Embedded deployment | In the backend system itself | The same system (local Gateway) |

The tasks below are the same in both options; what differs is the system you do them in and the
system alias you assign. The code consequence of the two options — local call or call with a
destination — is shown in [`../DESTINATION/Destination.abap`](../DESTINATION/Destination.abap).

## Register and activate the service

Transaction `/IWFND/MAINT_SERVICE` ("Activate and Maintain Services") registers a backend service
on the Gateway system
([Activate and Maintain Services](https://help.sap.com/doc/saphelp_gateway20sp12/2.0/en-US/56/cb9c43787b468b856a321edb63d611/content.htm)).
The same page names the IMG node: *SAP NetWeaver > SAP Gateway > OData Channel > Administration >
General Settings > Activate and Maintain Services*.

1. Choose **Add Service** and enter the system alias of the backend. The services that the backend
   offers are listed once an alias is given.
2. Select the service, for example `ZSM_SRV`, and confirm the technical names the transaction
   proposes.
3. Enter a package for the generated objects, or choose **Local Object**, which assigns `$TMP` and
   keeps the registration out of transports (see [Transport the registration](#transport-the-registration)).
4. Check the lower part of the screen: the service needs an active ICF node and at least one system
   alias (next two sections).

> 💡 **Scripted activation.** SAP documents the class `/IWFND/CL_MGW_ACTIVATION_API` for activating
> services without the dialog; its functionality is described as largely similar to
> `/IWFND/MAINT_SERVICE`
> ([/IWFND/CL_MGW_ACTIVATION_API](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/28/979be44b1646d09c91a1c480fa71f8/content.htm)).

> 🔐 **Registration is not authorization.** A registered service is reachable by every user who
> may call its ICF node. Business authorization stays in the DPC or the class it calls (GW Rule
> 7.1); model flags do not replace it (GW Rule 3.3).

## Define and assign the system alias

A system alias names the backend a service talks to. It is defined once per system and then
assigned to each service.

**Define** — IMG *SAP NetWeaver > SAP Gateway > OData Channel > Configuration > Connection
Settings > SAP Gateway to SAP System > Manage SAP System Aliases*
([Creating an SAP System Alias](https://help.sap.com/saphelp_gateway20sp12/helpdata/en/a7/032722533541109b77a34bb23c6978/content.htm)).
The entry holds the alias name, the RFC destination, the system ID and client of the target, and
two flags:

| Flag | Meaning on the SAP Help page |
|---|---|
| Local SAP GW | The local Gateway instance processes the request itself; for a local alias the RFC destination is usually `NONE` |
| For Local App | The alias is to be used by the backend (BEP) |

**Assign** — in `/IWFND/MAINT_SERVICE`, select the service and add the alias in the *System
Aliases* area; the button opens the customizing activity that assigns aliases to services
([Activate and Maintain Services](https://help.sap.com/doc/saphelp_gateway20sp12/2.0/en-US/56/cb9c43787b468b856a321edb63d611/content.htm)).
Mark one assignment as the default. How the hub chooses among several aliases, and the
routing parameters `;o=` and `;mo`, are described in
[`../DESTINATION/README.md`](../DESTINATION/README.md).

The DPC reads the destination from this configuration instead of naming it in code (GW Rules 2.7,
10.1). [`../DESTINATION/Destination.abap`](../DESTINATION/Destination.abap), Example 2, shows the
call; Example 1 shows the tables behind the configuration, for diagnosis only.

In the sandbox release used for this guide, the alias definitions are kept in `/IWFND/C_DFSYAL`
(maintenance view `/IWFND/V_DFSYAL`, "Manage SAP System Aliases") and the assignments in
`/IWFND/C_MGDEAM`. Maintain them only through the IMG and `/IWFND/MAINT_SERVICE`.

> 📝 **Not a released API.** Verify availability and stability in your system.

## ICF node of the service

Every OData V2 service is served below the ICF path `/sap/opu/odata/`, for example
`https://example.sap.system:44300/sap/opu/odata/sap/ZSM_SRV/`. The node is created together with
the service, and new ICF services are delivered inactive for security reasons
([ICF Services](https://help.sap.com/doc/saphelp_gateway20sp12/2.0/en-US/ad/ff9a1da7aa4ddbab594ff2f13d09db/content.htm)).

- **Activate** the node from the *ICF Nodes* area of `/IWFND/MAINT_SERVICE`, or in transaction
  `SICF` with *Service/Host > Activate*, for the node alone or with its subnodes. Activate only the
  nodes you need.
- **Logon procedure.** The logon configuration of Gateway is handled in the ICF layer. In `SICF`,
  open the node and set the logon procedure on the *Logon Data* tab
  ([Logon Using Service Data](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/48/c7c22cda5e31ebe10000000a42189b/content.htm)).
  Keep the procedure that authenticates the calling user; do not store a fixed user and password
  in the node, so that `sy-uname` stays the caller (GW Rule 7.2;
  [ABAPGuide Rule 8.13](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#813-check-business-authorizations-in-every-http-handler-and-store-no-logon-data-in-a-service)).
- **CSRF check.** Leave the token check of the node switched on (GW Rule 7.4).

> 📝 **Custom HTTP handlers are a different topic.** A handler class of your own below `SICF`,
> outside the Gateway framework, is covered by ABAPGuide chapter 25, section "Providing an HTTP
> Service":
> [`https://github.com/serhatmercan/ABAPGuide/blob/master/25-HTTP-REST/README.md`](https://github.com/serhatmercan/ABAPGuide/blob/master/25-HTTP-REST/README.md).

## Clean up the metadata cache

Gateway caches the model on the hub and on the backend. After a changed model provider class is
imported, the cache has to be cleaned up; on the backend this is a manual step
([Metadata Cache](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/b8/fd2651c294256ee10000000a445394/content.htm)).

| Where | IMG activity (SAP Help) |
|---|---|
| Hub | *SAP NetWeaver > SAP Gateway > OData Channel > Administration > Cache Settings > Metadata Cache > Clear Cache* |
| Backend | *SAP NetWeaver > SAP Gateway Service Enablement > Backend OData Channel > Support Utilities > Clear Cache* |

From `/IWFND/MAINT_SERVICE`, the hub cache is also reachable with *Goto > Cleanup of Model Cache*
([Activate and Maintain Services](https://help.sap.com/doc/saphelp_gateway20sp12/2.0/en-US/56/cb9c43787b468b856a321edb63d611/content.htm)).
In an embedded deployment both caches are in the same system; clean both.

> ⚠️ **VERSION-DEPENDENT: cache transactions.** The transactions `/IWFND/CACHE_CLEANUP` (hub) and
> `/IWBEP/CACHE_CLEANUP` (backend), with the reports `/IWFND/R_MED_CACHE_CLEANUP` and
> `/IWBEP/R_MGW_MED_CACHE_CLEANUP`, exist in the sandbox release used for this guide. No SAP Help
> page found for this chapter names them; use the IMG activities above where they differ.

## Service versions

A registered service has a version. The URL can select it with a segment parameter, for example
`/sap/opu/odata/sap/ZSM_SRV;v=2/`, and `/IWFND/MAINT_SERVICE` itself opens the service document
with `;v=0001`
([OData in SAP Gateway - Feature Overview](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/97/422751c639276ee10000000a445394/content.htm),
[Activate and Maintain Services](https://help.sap.com/doc/saphelp_gateway20sp12/2.0/en-US/56/cb9c43787b468b856a321edb63d611/content.htm)).
A URL without the parameter reaches the default version **[verify]**.

Use a new version when a change would break existing consumers — a removed or renamed property, a
changed key, a changed meaning — and keep the old version running until its consumers have moved.
Compatible additions stay in the current version. This is a team rule.

> ⚠️ **VERSION-DEPENDENT: versioning in SEGW.** How a new service version is created from a SEGW
> project depends on the release and was not verified for this guide. Check the documentation of
> your `SAP_GWFND` release.

## Extend a service with the SEGW function Redefine

In SEGW, **Redefine** builds a new project on top of an existing service. SAP Help describes the
result as a new model provider class that includes the MPC of the source service, and a new data
provider class that inherits from the DPC of the source service. The new project can add a
property to an existing entity, a new entity, a new function import, or an association with its
navigation property. The model is extended in the new `MPC_EXT`, the runtime behaviour in the new
`DPC_EXT`, and conversion exits work for the added properties without code
([Extending an OData Service Using Service Builder](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/c9/72141b977a4182930c192bfaf2c0b1/content.htm)).

The same page lists these limits:

- the RFC mapping editor cannot be used to generate the DPC;
- a composed service cannot be redefined;
- a service from another BEP system cannot be redefined;
- DDIC binding is not supported when the backend system is not the system that runs the
  Gateway components;
- for an entity bound to a DDIC structure, SEGW does not let you change the ABAP type of a
  property.

Choose the change by who owns the source and who consumes the service. These are team rules:

| Situation | Change |
|---|---|
| A service you do not own, for example an SAP service, needs more fields or operations | Redefine it into a project of your own |
| Your service changes in a way that breaks its consumers | A new version of the same service (see [Service versions](#service-versions)) |
| Different consumers need a different model or different authorization | A new service |

"Redefine a method" is something else: it means overriding one method of the generated class in
`MPC_EXT` or `DPC_EXT` (GW Rules 3.2 and 4.1).

> ⚠️ **VERSION-DEPENDENT: SEGW Redefine.** The description and the limits come from the SAP Help
> page for SAP NetWeaver 7.5. Check the documentation of your `SAP_GWFND` release.

## Transport the registration

Registering a service creates repository objects on the Gateway system. SAP Help states that this
object is used to transport an activated service, for example from a development to a production
system, and that **Local Object** keeps it in `$TMP`, untransported
([Activate and Maintain Services](https://help.sap.com/doc/saphelp_gateway20sp12/2.0/en-US/56/cb9c43787b468b856a321edb63d611/content.htm)).
The activation API takes a transport request as a parameter
([/IWFND/CL_MGW_ACTIVATION_API](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/28/979be44b1646d09c91a1c480fa71f8/content.htm)).

- In the sandbox release used for this guide, a registered service appears as objects of the types
  `IWSG` (service group, named after the service and its four-digit version) and `IWOM` (model),
  plus an ICF node of type `SICF`. Their transport type follows from the package you enter
  **[verify]**.
- System alias definitions and their assignment to services are client-specific customizing
  (delivery class C of `/IWFND/C_DFSYAL` and `/IWFND/C_MGDEAM`). Whether your landscape records them
  in a customizing request or maintains them per system **[verify]**. Because each system reaches a
  different backend, check the alias in every target system after the import.
- After the import, activate the ICF node in the target system if it arrives inactive, and clean
  up the metadata cache (sections above).

> ⚠️ **Do not register in production by hand.** Register in development with a package, transport,
> and repeat only the per-system steps (alias, ICF activation, cache) in the target. A
> registration made by hand in each system drifts between systems. This is a team rule.

## Related

- [`../TROUBLESHOOTING/README.md`](../TROUBLESHOOTING/README.md) — what to check when the service
  does not answer as expected
- [`../DESTINATION/README.md`](../DESTINATION/README.md) — routing among several aliases,
  `;o=`, `;mo` and trusted RFC
- [`../DESTINATION/Destination.abap`](../DESTINATION/Destination.abap) — reading the system alias
  in the DPC
- [`../docs/Gateway-Development-Rules.md`](../docs/Gateway-Development-Rules.md) — GW Rules 2.7,
  7.2, 7.4 and 10.1 behind these tasks
- [`../ODATA/README.md`](../ODATA/README.md) — URI anatomy of the service root
- [`../CLASSIC-GATEWAY-VS-MODERN-SERVICE-MODEL.md`](../CLASSIC-GATEWAY-VS-MODERN-SERVICE-MODEL.md) —
  where SEGW registration ends and the modern service model begins
