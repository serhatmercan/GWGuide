# GWGuide — A Practical SAP Gateway & OData V2 Reference

**At a glance**

- **57 numbered rules** in
  [`docs/Gateway-Development-Rules.md`](docs/Gateway-Development-Rules.md), sections 0–13. Each
  stands as one line in [`ai/AGENTS.md`](ai/AGENTS.md) (9.2 KB) for AI assistants;
  `python tools/build_compact_rules.py --check` keeps the file current
  ([For AI Assistants](#for-ai-assistants)).
- **30 content files:** `DPC_EXT` 14, `MPC_EXT` 3, `ODATA` 3, `BATCH` 2, `DATA_MODEL` 2,
  `DESTINATION` 2, `ADMINISTRATION` 1, `SYSTEM` 1, `TROUBLESHOOTING` 1, `docs` 1, plus the
  boundary map
  [`CLASSIC-GATEWAY-VS-MODERN-SERVICE-MODEL.md`](CLASSIC-GATEWAY-VS-MODERN-SERVICE-MODEL.md).
- **Lifecycle:** `CLASSIC BUT STILL RELEVANT`. SEGW and OData V2 are documented as they run in
  production; no deprecation claim.
- **Activation:** a code body is one `Activation :` result: a method body, an example, or
  a set of fragments checked together. Of the 31 code bodies in the 20 `.abap` files, 22 are activated and 9 are
  syntax-checked only, because they read placeholder DDIC objects or classes that were not
  created; none is left unchecked. Each file records its result in an `Activation :` header
  line. "Syntax-checked only" means that the check reported a missing placeholder and the code
  was neither activated nor run; for seven of the nine bodies the check was clean once stand-ins
  replaced the placeholders.
- **Tested on:** Standard ABAP (SAP_BASIS 758 SP03), in carrier classes; no service was
  registered or called.
- **Context7:** indexed as `/serhatmercan/gwguide`, benchmark score 89 (as of 2026-12-23).
- **Latest release:**
  [v2026.12.14](https://github.com/serhatmercan/GWGuide/releases/tag/v2026.12.14).

Working reference for building, extending and debugging **SEGW-based SAP Gateway services** —
the `MPC_EXT` / `DPC_EXT` service model behind a large share of productive SAP Fiori
applications. Patterns collected while implementing and maintaining these services in real
landscapes: CRUDQ, deep entities and `$expand`, media streams, function imports, query-option
handling, Gateway message and error handling, RFC destination resolution and value-help
integration.

The binding coding rules are in
[`docs/Gateway-Development-Rules.md`](docs/Gateway-Development-Rules.md); the cookbook files
below show the mechanisms they govern.

## Scope

- **Classic SAP Gateway / SEGW / OData V2.** Intentionally so — see
  [Why classic Gateway?](#why-classic-gateway)
- **A reference and cookbook, not a runnable application.** Most `.abap` files are independent
  method bodies, not complete classes.
- **Examples are illustrative** and must be adapted to the artefacts your own SEGW project
  generates. `Z`/`ZSM` object names, service names and types are placeholders.
- **Not official SAP documentation.** Behaviour varies across releases and support packages —
  validate in your own system.
- **Business authorization is the consuming application's responsibility.** See
  [Security & Authorization Boundary](#security--authorization-boundary).

## Highlights

| Topic | Where |
|---|---|
| Gateway development rules — numbered, with the evidence for framework behaviour | [`docs/Gateway-Development-Rules.md`](docs/Gateway-Development-Rules.md) |
| `GET_ENTITYSET` query handling — `$filter` → ranges, `$inlinecount`, `$orderby`, `$top`/`$skip`, and the order they belong in | [`DPC_EXT/METHODS/GetEntitySet.abap`](DPC_EXT/METHODS/GetEntitySet.abap) |
| The generic vs generated `GET_ENTITYSET` signature | [`DPC_EXT/METHODS/RuntimeGetEntitySet.abap`](DPC_EXT/METHODS/RuntimeGetEntitySet.abap) |
| Deep entities and `$expand` — `et_expanded_tech_clauses`, nested type contracts | [`GetExpandedEntity.abap`](DPC_EXT/METHODS/GetExpandedEntity.abap), [`GetExpandedEntitySet.abap`](DPC_EXT/METHODS/GetExpandedEntitySet.abap), [`Types.abap`](MPC_EXT/TYPES/Types.abap) |
| Composite create with a BAPI return-table check | [`DPC_EXT/METHODS/CreateDeepEntity.abap`](DPC_EXT/METHODS/CreateDeepEntity.abap) |
| Media streams — `$value`, Slug handling, MIME and Content-Disposition | [`CreateStream.abap`](DPC_EXT/METHODS/CreateStream.abap), [`GetStream.abap`](DPC_EXT/METHODS/GetStream.abap) |
| Function imports (`EXECUTE_ACTION`), including `GET` vs `POST` modelling | [`DPC_EXT/METHODS/ExecuteAction.abap`](DPC_EXT/METHODS/ExecuteAction.abap) |
| `MPC_EXT` annotations — labels, semantics, filter restrictions, value help, media, tree tables | [`Define.abap`](MPC_EXT/METHODS/Define.abap), [`UtilClass.abap`](MPC_EXT/METHODS/UtilClass.abap) |
| Gateway message container and business vs technical exceptions | [`DPC_EXT/METHODS/Exception.abap`](DPC_EXT/METHODS/Exception.abap) |
| RFC destination resolution, hub vs embedded deployment | [`DESTINATION/Destination.abap`](DESTINATION/Destination.abap) |
| Search-help / value-help integration | [`ODATA/StandardSearchHelps.md`](ODATA/StandardSearchHelps.md), [`ODATA/ValueHelpSources.md`](ODATA/ValueHelpSources.md) |

## Find It Fast

Topic → files and the sections of the Gateway rules that govern them.

| Topic | Files | Rules |
|---|---|---|
| The rule set: purpose, citing rules, ABAPGuide for all ABAP code | [Gateway-Development-Rules.md](docs/Gateway-Development-Rules.md) | [§0](docs/Gateway-Development-Rules.md#0-purpose-and-status) |
| Scope: classic Gateway vs the modern service model; the model of a new service | [CLASSIC-GATEWAY-VS-MODERN-SERVICE-MODEL.md](CLASSIC-GATEWAY-VS-MODERN-SERVICE-MODEL.md) | [§1](docs/Gateway-Development-Rules.md#1-scope-and-service-model) |
| OData V2 URIs, query options and SAP URL parameters | [ODATA/README.md](ODATA/README.md) | [§1](docs/Gateway-Development-Rules.md#1-scope-and-service-model), [§11](docs/Gateway-Development-Rules.md#11-performance) |
| SEGW data model: entity types, sets, associations, function imports, media | [DATA_MODEL/README.md](DATA_MODEL/README.md) | [§2](docs/Gateway-Development-Rules.md#2-naming), [§3](docs/Gateway-Development-Rules.md#3-model-mpc_ext) |
| Data types: `Edm.DateTime` vs `Edm.DateTimeOffset`, literals and JSON forms, decimals, amounts with `sap:unit`, conversion exits | [DataTypes.md](DATA_MODEL/DataTypes.md) | [§3](docs/Gateway-Development-Rules.md#3-model-mpc_ext), [§4](docs/Gateway-Development-Rules.md#4-data-provider-dpc_ext) |
| Model annotations in `DEFINE` and the annotation helper class | [Define.abap](MPC_EXT/METHODS/Define.abap), [UtilClass.abap](MPC_EXT/METHODS/UtilClass.abap) | [§3](docs/Gateway-Development-Rules.md#3-model-mpc_ext) |
| Deep-entity types and nested component names | [Types.abap](MPC_EXT/TYPES/Types.abap) | [§3](docs/Gateway-Development-Rules.md#3-model-mpc_ext) |
| Single-entity read: converted keys, not found | [GetEntity.abap](DPC_EXT/METHODS/GetEntity.abap) | [§4](docs/Gateway-Development-Rules.md#4-data-provider-dpc_ext), [§5](docs/Gateway-Development-Rules.md#5-messages-and-exceptions) |
| Entity-set read: `$filter`, `$inlinecount`, `$orderby`, `$top` / `$skip` | [GetEntitySet.abap](DPC_EXT/METHODS/GetEntitySet.abap), [RuntimeGetEntitySet.abap](DPC_EXT/METHODS/RuntimeGetEntitySet.abap) | [§4](docs/Gateway-Development-Rules.md#4-data-provider-dpc_ext), [§11](docs/Gateway-Development-Rules.md#11-performance) |
| `$expand` of an entity and of a collection, multi-level paths in `et_expanded_tech_clauses` | [GetExpandedEntity.abap](DPC_EXT/METHODS/GetExpandedEntity.abap), [GetExpandedEntitySet.abap](DPC_EXT/METHODS/GetExpandedEntitySet.abap) | [§4](docs/Gateway-Development-Rules.md#4-data-provider-dpc_ext), [§11](docs/Gateway-Development-Rules.md#11-performance) |
| Create, update and delete | [CreateEntity.abap](DPC_EXT/METHODS/CreateEntity.abap), [UpdateEntity.abap](DPC_EXT/METHODS/UpdateEntity.abap), [DeleteEntity.abap](DPC_EXT/METHODS/DeleteEntity.abap) | [§4](docs/Gateway-Development-Rules.md#4-data-provider-dpc_ext), [§6](docs/Gateway-Development-Rules.md#6-transaction-sap-luw), [§7](docs/Gateway-Development-Rules.md#7-security) |
| Deep create with a BAPI return-table check; header, items and details | [CreateDeepEntity.abap](DPC_EXT/METHODS/CreateDeepEntity.abap), [Types.abap](MPC_EXT/TYPES/Types.abap) | [§3](docs/Gateway-Development-Rules.md#3-model-mpc_ext), [§5](docs/Gateway-Development-Rules.md#5-messages-and-exceptions), [§6](docs/Gateway-Development-Rules.md#6-transaction-sap-luw) |
| Function imports (`EXECUTE_ACTION`), `GET` vs `POST` | [ExecuteAction.abap](DPC_EXT/METHODS/ExecuteAction.abap) | [§3](docs/Gateway-Development-Rules.md#3-model-mpc_ext), [§7](docs/Gateway-Development-Rules.md#7-security) |
| Media streams: upload, download, `$value` lists | [CreateStream.abap](DPC_EXT/METHODS/CreateStream.abap), [GetStream.abap](DPC_EXT/METHODS/GetStream.abap), [DocumentGetEntitySet.abap](DPC_EXT/METHODS/DocumentGetEntitySet.abap) | [§8](docs/Gateway-Development-Rules.md#8-media-streams) |
| Message container; business vs technical exceptions | [Exception.abap](DPC_EXT/METHODS/Exception.abap) | [§5](docs/Gateway-Development-Rules.md#5-messages-and-exceptions) |
| Transaction handling (SAP LUW): local and remote calls, changesets | [UpdateEntity.abap](DPC_EXT/METHODS/UpdateEntity.abap), [BATCH/README.md](BATCH/README.md) | [§6](docs/Gateway-Development-Rules.md#6-transaction-sap-luw) |
| `$batch` and changesets; `CHANGESET_BEGIN` / `PROCESS` / `END`, defer mode | [BATCH/README.md](BATCH/README.md), [Changeset.abap](BATCH/Changeset.abap) | [§6](docs/Gateway-Development-Rules.md#6-transaction-sap-luw), [§9](docs/Gateway-Development-Rules.md#9-batch) |
| RFC destinations and the system alias; routing with `;o=`, `;mo`, default alias, trusted RFC | [DESTINATION/README.md](DESTINATION/README.md), [Destination.abap](DESTINATION/Destination.abap) | [§10](docs/Gateway-Development-Rules.md#10-destinations-and-system-alias) |
| Caller identity and request metadata | [UserInfo.abap](SYSTEM/UserInfo.abap) | [§7](docs/Gateway-Development-Rules.md#7-security) |
| Value helps: search helps and DDIC sources | [StandardSearchHelps.md](ODATA/StandardSearchHelps.md), [ValueHelpSources.md](ODATA/ValueHelpSources.md), [GetEntitySet.abap](DPC_EXT/METHODS/GetEntitySet.abap) | [§2](docs/Gateway-Development-Rules.md#2-naming), [§7](docs/Gateway-Development-Rules.md#7-security) |
| Administration: registration, system alias, ICF node, metadata cache, versions, SEGW Redefine, transport | [ADMINISTRATION/README.md](ADMINISTRATION/README.md) | [§2](docs/Gateway-Development-Rules.md#2-naming), [§7](docs/Gateway-Development-Rules.md#7-security), [§10](docs/Gateway-Development-Rules.md#10-destinations-and-system-alias) |
| Troubleshooting: symptom, cause, tool and fix; error logs, traces, short dumps | [TROUBLESHOOTING/README.md](TROUBLESHOOTING/README.md) | [§4](docs/Gateway-Development-Rules.md#4-data-provider-dpc_ext), [§5](docs/Gateway-Development-Rules.md#5-messages-and-exceptions), [§6](docs/Gateway-Development-Rules.md#6-transaction-sap-luw) |
| Testing, quality gates and AI assistance | [Gateway-Development-Rules.md](docs/Gateway-Development-Rules.md) | [§12](docs/Gateway-Development-Rules.md#12-testing), [§13](docs/Gateway-Development-Rules.md#13-quality-gates-and-ai-assistance) |

## Why Classic Gateway?

SEGW / `MPC_EXT` / `DPC_EXT` / OData V2 is the service model a great deal of running SAP Fiori
estate is built on, and it is maintained and extended continuously. This repository documents
that model accurately rather than treating it as a stepping stone.

> **Lifecycle:** `CLASSIC BUT STILL RELEVANT`. SEGW and OData V2 remain in productive use and
> in active maintenance; this repository makes no deprecation claim about them.

[`CLASSIC-GATEWAY-VS-MODERN-SERVICE-MODEL.md`](CLASSIC-GATEWAY-VS-MODERN-SERVICE-MODEL.md)
explains the scope decision, orients the classic model against CDS / service definition /
service binding / RAP / OData V4, and states what deliberately belongs elsewhere.

## Repository Structure

```
ADMINISTRATION/              tasks around a registered service
  README.md                  registration, system alias, ICF node,
                             metadata cache, versions, SEGW Redefine,
                             transport
ai/                          files for AI assistants
  AGENTS.md                  compact rule file, generated
BATCH/                       $batch requests and changesets
  Changeset.abap             CHANGESET_BEGIN / _PROCESS / _END, defer mode
  README.md                  $batch multipart requests and changesets
CLASSIC-GATEWAY-VS-MODERN-SERVICE-MODEL.md
CLAUDE.md                    instructions for AI assistants working here
context7.json                Context7 configuration and rules
DATA_MODEL/                  SEGW data model and Edm data types
  DataTypes.md               Edm types: dates, times, decimals, amounts,
                             conversion exits
  README.md                  SEGW data model: entity types, complex types,
                             function imports, media resources
DESTINATION/                 routing to the backend: system alias, RFC
  Destination.abap           RFC destination / system alias resolution
  README.md                  system alias routing: ;o=, ;mo, default
                             alias, trusted RFC vs technical user
docs/                        the numbered Gateway rules
  Gateway-Development-Rules.md  binding coding rules, numbered
DPC_EXT/                     data provider: DPC_EXT method bodies
  METHODS/
    CreateDeepEntity.abap    CREATE_DEEP_ENTITY, one and two levels
    CreateEntity.abap        CREATE_ENTITY (skeleton)
    CreateStream.abap        CREATE_STREAM - media upload
    DeleteEntity.abap        DELETE_ENTITY + LUW / authorization notes
    DocumentGetEntitySet.abap  media list with $value URLs
    Exception.abap           canonical error / message handling
    ExecuteAction.abap       function imports
    GetEntity.abap           GET_ENTITY, converted vs raw keys
    GetEntitySet.abap        GET_ENTITYSET - six query patterns
    GetExpandedEntity.abap   GET_EXPANDED_ENTITY
    GetExpandedEntitySet.abap  GET_EXPANDED_ENTITYSET
    GetStream.abap           GET_STREAM - media download
    RuntimeGetEntitySet.abap generic runtime GET_ENTITYSET
    UpdateEntity.abap        UPDATE_ENTITY + local/remote LUW
LICENSE
MPC_EXT/                     model provider: DEFINE, helper class, types
  METHODS/
    Define.abap              DEFINE annotation examples
    UtilClass.abap           ZCL_ZSM_MPC_UTIL annotation helper
  TYPES/
    Types.abap               deep-entity type fragments
ODATA/                       OData V2 protocol and value-help sources
  README.md                  URI anatomy + OData V2 query reference
  StandardSearchHelps.md     standard SAP search helps (SHLP)
  ValueHelpSources.md        DDIC check/text tables for value helps
SYSTEM/                      caller identity and request context
  UserInfo.abap              request context, user identity
TROUBLESHOOTING/             from a symptom to its cause and fix
  README.md                  symptom -> cause -> tool -> fix
tools/                       scripts: compact rules, release notes
  build_compact_rules.py     builds and checks ai/AGENTS.md
  release_notes.py           release notes grouped by folder
```

## Learning Path

| # | Topic | What you learn |
|---|---|---|
| 1 | [OData V2 reference](ODATA/README.md) | URI anatomy, query options, key and literal syntax, escaping |
| 2 | [SEGW data model](DATA_MODEL/README.md) · [data types](DATA_MODEL/DataTypes.md) | Entity types, associations, complex types, function imports, media; dates, decimals, amounts and conversion exits in V2 |
| 3 | [Error & message handling](DPC_EXT/METHODS/Exception.abap) | Message container, business vs technical exceptions — **read this before the code that can fail** |
| 4 | [`MPC_EXT` annotations](MPC_EXT/METHODS/Define.abap) · [helper class](MPC_EXT/METHODS/UtilClass.abap) | Labels, semantics, filter/sort flags, value help, media, tree tables |
| 5 | [`GET_ENTITY`](DPC_EXT/METHODS/GetEntity.abap) | Key extraction, conversion exits, not-found behaviour |
| 6 | [`GET_ENTITYSET`](DPC_EXT/METHODS/GetEntitySet.abap) | `$filter` → ranges, and why the order filter → count → sort → page matters |
| 7 | [Generic `GET_ENTITYSET`](DPC_EXT/METHODS/RuntimeGetEntitySet.abap) | The generic runtime signature, and safe dynamic `$orderby` |
| 8 | [`CREATE`](DPC_EXT/METHODS/CreateEntity.abap) · [`UPDATE`](DPC_EXT/METHODS/UpdateEntity.abap) · [`DELETE`](DPC_EXT/METHODS/DeleteEntity.abap) | Reading the payload, propagating messages, why the method never commits |
| 9 | [`$expand`](DPC_EXT/METHODS/GetExpandedEntity.abap) · [collections](DPC_EXT/METHODS/GetExpandedEntitySet.abap) | Resolving expands yourself and declaring `et_expanded_tech_clauses` |
| 10 | [Deep entity](DPC_EXT/METHODS/CreateDeepEntity.abap) · [types](MPC_EXT/TYPES/Types.abap) | Composite create on one and two levels, nested-component naming, cardinality |
| 11 | [Function imports](DPC_EXT/METHODS/ExecuteAction.abap) | `EXECUTE_ACTION`, parameter conversion, `GET` vs `POST` |
| 12 | [Media streams](DPC_EXT/METHODS/CreateStream.abap) · [download](DPC_EXT/METHODS/GetStream.abap) · [list](DPC_EXT/METHODS/DocumentGetEntitySet.abap) | `$value`, Slug as untrusted metadata, MIME and Content-Disposition |
| 13 | [Destinations](DESTINATION/Destination.abap) · [routing](DESTINATION/README.md) | System alias vs RFC destination, hub vs embedded, LUW consequences, routing among several aliases |
| 14 | [Value helps](ODATA/StandardSearchHelps.md) · [sources](ODATA/ValueHelpSources.md) | Search helps and DDIC tables behind a value help |
| 15 | [Request context](SYSTEM/UserInfo.abap) | Authenticated identity vs client-supplied request metadata |
| 16 | [`$batch`](BATCH/README.md) · [changeset methods](BATCH/Changeset.abap) | Multipart requests, changesets, changeset atomicity, defer mode |
| 17 | [Administration](ADMINISTRATION/README.md) | Registering and activating a service, system alias, ICF node, cache, versions, SEGW Redefine, transport |
| 18 | [Troubleshooting](TROUBLESHOOTING/README.md) | From a symptom to its cause: error logs, traces, and the rule behind each fix |

## Quick OData V2 Reference

| Purpose | Example |
|---|---|
| Entity set | `GET /sap/opu/odata/sap/ZSM_SRV/HeaderSet` |
| Single entity | `GET /sap/opu/odata/sap/ZSM_SRV/HeaderSet('4500000005')` |
| Composite key | `GET /sap/opu/odata/sap/ZSM_SRV/ItemSet(DocumentNumber='4500000000',ItemNumber='00010')` |
| Numeric key | `GET /sap/opu/odata/sap/ZSM_SRV/ProductSet(42)` |
| GUID key | `GET /sap/opu/odata/sap/ZSM_SRV/DocumentSet(guid'005056a5-1f2e-1eda-8fb2-1a2b3c4d5e6f')` |
| `$filter` | `GET /sap/opu/odata/sap/ZSM_SRV/HeaderSet?$filter=CreatedOn ge datetime'2021-12-26T00:00:00'` |
| `$filter` with a quote | `GET /sap/opu/odata/sap/ZSM_SRV/HeaderSet?$filter=CreatedBy eq 'O''Brien'` |
| `$orderby` | `GET /sap/opu/odata/sap/ZSM_SRV/HeaderSet?$orderby=CreatedOn desc` |
| `$select` | `GET /sap/opu/odata/sap/ZSM_SRV/HeaderSet?$select=CreatedBy,CompanyCode,DocumentNumber` |
| `$expand` | `GET /sap/opu/odata/sap/ZSM_SRV/HeaderSet('4500000005')?$expand=HeaderToItemNav` |
| Navigation | `GET /sap/opu/odata/sap/ZSM_SRV/HeaderSet('4500000005')/HeaderToItemNav` |
| `$top` / `$skip` | `GET /sap/opu/odata/sap/ZSM_SRV/HeaderSet?$top=10&$skip=10` |
| `$count` | `GET /sap/opu/odata/sap/ZSM_SRV/HeaderSet/$count` |
| `$inlinecount` | `GET /sap/opu/odata/sap/ZSM_SRV/HeaderSet?$inlinecount=allpages` |
| `$value` (media) | `GET /sap/opu/odata/sap/ZSM_SRV/DocumentSet('0000000001')/$value` |
| `$metadata` | `GET /sap/opu/odata/sap/ZSM_SRV/$metadata` |
| `$batch` | `POST /sap/opu/odata/sap/ZSM_SRV/$batch` |

Notes:

- Spaces are shown unencoded for readability. Real requests must percent-encode the query
  string (`%20`, `%27`, `%2c`). `/IWFND/GW_CLIENT` accepts them as typed.
- A single quote inside a string literal is escaped by **doubling** it.
- `$search` is **not** an OData V2 system query option. SAP Gateway instead passes a free-text
  `search=` parameter to the DPC as `IV_SEARCH_STRING`, which the service interprets itself.
- `$format=xlsx` is **SAP-specific**, not standard OData V2, and its availability depends on
  the Gateway release and service configuration.

Full reference with literal forms, escaping and encoding: [`ODATA/README.md`](ODATA/README.md).

## SAP Gateway Transactions

| Transaction | Purpose |
|---|---|
| `SEGW` | Service Builder — model, generate `MPC_EXT` / `DPC_EXT` |
| `/IWFND/MAINT_SERVICE` | Register/activate services, maintain the system alias, clean the metadata cache |
| `/IWFND/GW_CLIENT` | Test OData requests directly against the Gateway hub, including `$batch` |
| `/IWFND/ERROR_LOG` | Gateway hub error log |
| `/IWBEP/ERROR_LOG` | Backend (BEP) error log |
| `/IWFND/TRACES` | Configure the payload trace and the performance trace |
| `SICF` | Activate the ICF node of the service and maintain its logon settings |
| `ST22` | Short dumps of a request that ended with a runtime error |
| `/IWFND/CACHE_CLEANUP` / `/IWBEP/CACHE_CLEANUP` | Clean the metadata cache on the hub / on the backend (see the note below) |
| `SE11` / `SE24` | Verify DDIC search helps and `/IWBEP/*` interface signatures in your own release |

> ⚠️ **VERSION-DEPENDENT: cache transactions.** `/IWFND/CACHE_CLEANUP` and
> `/IWBEP/CACHE_CLEANUP` exist in the sandbox release used for this guide, but no SAP Help page
> found for it names them. The documented way is the IMG activity or *Goto > Cleanup of Model
> Cache* in `/IWFND/MAINT_SERVICE`; see
> [`ADMINISTRATION/README.md`](ADMINISTRATION/README.md#clean-up-the-metadata-cache).
> [`TROUBLESHOOTING/README.md`](TROUBLESHOOTING/README.md) explains the error logs, traces and
> dumps.

## Transaction Handling (SAP LUW)

The framework owns the transaction of every Gateway request. A CRUD method changes data and
returns; it does not commit. The binding rules are 6.1–6.4 in
[`docs/Gateway-Development-Rules.md`](docs/Gateway-Development-Rules.md); this section
summarises them.

### A. Standalone (non-`$batch`) requests

A single OData request reaches one CRUD method directly, without the changeset methods.

1. **Never commit in a CRUD method.** No `COMMIT WORK`, no `ROLLBACK WORK`, no local
   `BAPI_TRANSACTION_COMMIT`. After the method returns without an exception, the framework
   commits the request (GW Rules 6.1, 6.3).
2. **Check before you change, and raise on failure.** Evaluate a BAPI return table for `E`
   (error) and `A` (abort), and treat `X` as a failure too, as a defensive check
   ([ABAPGuide Rule 6.9](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#69-turn-sy-subrc-and-bapi-return-tables-into-exceptions-at-the-boundary),
   GW Rule 5.4). On failure, fill the message container and raise. The framework does not roll
   back a failed request, so treat direct database changes made before the exception as
   committed (GW Rule 6.3).
3. **A remote `CALL FUNCTION ... DESTINATION` runs in its own LUW on the target system.** The
   framework's commit does not reach it. Close a remote BAPI with `BAPI_TRANSACTION_COMMIT`
   on the same destination, after the check of point 2, under the banner
   `" STANDALONE REQUEST ONLY - DO NOT COPY INTO CHANGESET PROCESSING` (GW Rule 6.4). A local
   call shares the request's LUW and follows point 1. See
   [`DESTINATION/Destination.abap`](DESTINATION/Destination.abap).

### B. `$batch` changesets

A changeset is an **atomic LUW** spanning several operations.

4. **The framework commits a changeset after `CHANGESET_END`, or rolls it back if an operation
   failed.** A `COMMIT WORK` or `ROLLBACK WORK` inside a CRUD method during changeset processing
   with several operations ends batch processing with a short dump (GW Rules 6.1, 6.2).
5. **A premature commit destroys changeset atomicity.** Once operation 1 has committed, a
   failure in operation 3 can no longer undo it. That holds for a remote commit too, so a remote
   commit is never issued inside a changeset with several operations (GW Rule 6.4).
6. **Several modifying operations in one changeset need the changeset methods.** Redefine
   `CHANGESET_BEGIN` to accept them, and write either per operation without a commit or
   collected in `CHANGESET_END` / `CHANGESET_PROCESS` (GW Rule 6.2). See
   [`BATCH/README.md`](BATCH/README.md).

### Both cases

7. **`commit_work( )` and `rfc_save_log( )` are helpers of the SEGW-generated DPC.**
   `commit_work( )` calls `BAPI_TRANSACTION_COMMIT`, locally for an initial or `NONE`
   destination, so it is only valid on the remote branch of point 3. `rfc_save_log( )` also
   receives the message container; do not rely on it to raise.

> ⚠️ **VERSION-DEPENDENT: generated DPC helpers.** The behaviour of `commit_work( )` and
> `rfc_save_log( )` was read in the generated source on one release. Check the generated DPC of
> your own service.

[`DPC_EXT/METHODS/CreateDeepEntity.abap`](DPC_EXT/METHODS/CreateDeepEntity.abap) shows case
A without a commit; [`DPC_EXT/METHODS/UpdateEntity.abap`](DPC_EXT/METHODS/UpdateEntity.abap)
shows point 3, with `commit_work( )` on the remote branch only.

## Security & Authorization Boundary

**Authentication is not authorization.**

SAP Gateway authenticates the caller (SSO / SAML / OAuth / basic), enforces CSRF protection on
modifying requests, and checks that the user may reach the **service**. It does **not** decide
whether that user may read *this* purchase order, download *this* document, delete *this*
record, or see *that* employee.

Consequences worth stating explicitly:

- **Model flags are metadata, not security.** `set_creatable( )`, `set_updatable( )`,
  `set_deletable( )` and an unimplemented `DELETE_ENTITY` shape `$metadata` and what a Fiori
  UI renders. A direct HTTP request is unaffected.
- **A key in the URL is a client-supplied value.** Document IDs, entity keys and stream keys
  are chosen by the caller and can be enumerated. Authorize before returning content.
- **HTTP request headers are not identity.** A header such as `request_user` is
  attacker-controllable. Use `sy-uname` for anything security-relevant. See
  [`SYSTEM/UserInfo.abap`](SYSTEM/UserInfo.abap).
- **Trusted RFC propagates identity, not authorization.** The called function module is still
  responsible for checking whether that user may perform the action. Where a destination uses a
  technical user, the caller's identity is lost entirely and all authorization must happen
  before the call.
- **A state-changing function import should be modelled as `POST`, not `GET`.** `GET` is
  defined as safe, may be prefetched or cached, and bypasses CSRF token enforcement.
- **Value helps over personal data need the application's own authorization.** A search help
  does not carry it.

The examples in this repository mark where an authorization check belongs and **deliberately
do not invent an authorization object**, because the correct one is application-specific.
Treat every such marker as required work, not as an optional extra.

## For AI Assistants

1. **Copy the rules into your project.** Put [`ai/AGENTS.md`](ai/AGENTS.md), one line per
   Gateway rule, at the root of your ABAP project. Several AI coding tools read a file of that
   name; whether yours does, and how it combines AGENTS.md with its own instruction file, is
   described in your tool's documentation. If it does not read AGENTS.md, import or reference
   the file from the instruction file it does read.
2. **Add ABAPGuide's rules for all ABAP code.** `MPC_EXT` and `DPC_EXT` methods, helper classes
   and called function modules follow ABAPGuide's rules (GW Rule 0.2). Import ABAPGuide's
   compact file next to this one:
   [`https://github.com/serhatmercan/ABAPGuide/blob/master/ai/AGENTS.md`](https://github.com/serhatmercan/ABAPGuide/blob/master/ai/AGENTS.md).
3. **Point the assistant to a file for details.** Clone this repository next to your project
   and name files and rules in your prompts ("follow DPC_EXT/METHODS/GetEntitySet.abap and GW
   Rules 4.3 and 11.1"). The section "Where to look" at the end of `ai/AGENTS.md` maps topics
   to files and rule sections, as the table [Find It Fast](#find-it-fast) does here.
4. **Give it the full rule set** when detail matters more than size:
   [`docs/Gateway-Development-Rules.md`](docs/Gateway-Development-Rules.md).
5. **Working on this repository itself:** [`CLAUDE.md`](CLAUDE.md) holds its conventions, and
   [`context7.json`](context7.json) configures how Context7 indexes it.
6. **With Context7:** the guide is indexed as `/serhatmercan/gwguide`.

`ai/AGENTS.md` is generated by `tools/build_compact_rules.py` from the rules and the table
[Find It Fast](#find-it-fast). After a change to either, regenerate it;
`python tools/build_compact_rules.py --check` must pass. `tools/release_notes.py` writes release
notes grouped by folder.

## Gateway Classes & Interfaces

Only APIs actually used in this repository:

| API | Used for |
|---|---|
| `/IWBEP/IF_MGW_APPL_SRV_RUNTIME` | DPC_EXT runtime methods — CRUDQ, deep entities, expands, streams, function imports |
| `/IWBEP/IF_MGW_APPL_TYPES` | Changeset request and response types (`ty_s_changeset_request`, `ty_s_changeset_response`) |
| `/IWBEP/CL_MGW_REQUEST` | Request details and headers — *diagnostics only* |
| `/IWBEP/IF_MGW_ODATA_MODEL`, `…_ENTITY_TYP`, `…_ENTITY_SET`, `…_PROPERTY`, `…_ANNOTATION` | MPC_EXT model access |
| `/IWBEP/IF_MGW_ODATA_ANNOTATABL` | `sap:` MED annotations |
| `/IWBEP/IF_MGW_VOCAN_MODEL` and the `…_VOCAN_*` family | Vocabulary annotations (`ValueList`) |
| `/IWBEP/CX_MGW_MED_EXCEPTION` | Modelling errors in `DEFINE` |
| `/IWBEP/CL_MGW_DATA_UTIL` | `filtering( )`, `orderby( )`, `paging( )` |
| `/IWBEP/CX_MGW_BUSI_EXCEPTION`, `/IWBEP/CX_MGW_TECH_EXCEPTION` | Business (4xx-class) vs technical (5xx-class) errors |
| `/IWBEP/IF_MESSAGE_CONTAINER` | `add_message`, `add_message_text_only`, `add_messages_from_bapi` |
| `/IWBEP/IF_SB_DPC_COMM_SERVICES` | `rfc_save_log( )`, `commit_work( )` |
| `/IWBEP/IF_SB_GENDPC_SHLP_DATA` | `get_search_help_values( )` — DDIC search helps |
| `/IWBEP/IF_MGW_CONV_SRV_RUNTIME`, `/IWBEP/IF_MGW_DP_FACADE`, `/IWBEP/CL_SB_GEN_DPC_RT_UTIL` | RFC destination resolution |
| `/IWFND/C_MGDEAM`, `/IWFND/I_MED_SRH`, `/IWFND/C_DFSYAL` | Gateway configuration tables — *commented counter-example only* |

> 📝 **Not a released API.** The `/IWFND/` configuration tables, `/IWBEP/CL_MGW_DATA_UTIL`,
> `/IWBEP/CL_SB_GEN_DPC_RT_UTIL` and `/IWBEP/CL_MGW_REQUEST` above are not released APIs.
> Verify availability and stability in your system.

Signatures vary across `SAP_GWFND` releases. Release-dependent signatures and behaviour are
labelled `VERSION-DEPENDENT` in the code, and framework classes that are not released carry
`NOT A RELEASED API - verify in your system.`

## Conventions & Scope

- **Most `.abap` files are cookbook method bodies, not complete classes.** Files containing
  several `METHOD` blocks — sometimes with the *same* name — hold **independent alternative
  implementations** of one generated method. Pick one; do not paste them together. Each such
  file states this in its header.
- **Alternatives are never left both active.** Where two approaches are shown, one is live and
  the other is commented out, so nothing is sorted twice or appended twice.
- **Identifiers are placeholders.** The project `ZSM`, the service `ZSM_SRV`, `zcl_zsm_*`,
  `ZSM_FM_*`, `zsm_t_*`, `zsm_s_*`, `zsm_tt_*`, `zsm_e_*`, the message class `zsm_msg` and the
  entity, property and service names stand in for what your own SEGW project generates. They
  will not exist in your system as-is.
- **Standard SAP objects are real.** Tables (`MARA`, `T001`, …), search helps (`H_T001`,
  `MAT0M`, `PM02`, …) and `/IWBEP/*` / `/IWFND/*` APIs are named accurately.
- **Uncertainty is labelled, not guessed.** Release-specific signatures and behaviours carry a
  `VERSION-DEPENDENT` label; framework classes that are not released carry a
  "Not a released API" note.
- **Validation is recorded per file.** Every `.abap` file was put into carrier classes in a
  sandbox and activated or syntax-checked; its `Activation :` header line says which. No service
  was registered or called, and nothing was ATC-checked. Treat every example as a pattern to
  adapt and check in your own system, not as drop-in code.

## Disclaimer

- Independent reference examples, not official SAP documentation, and not endorsed by SAP.
- Behaviour varies across SAP releases and support packages — validate in your own system
  before relying on it.
- Examples are illustrative and are **not production-ready as written**: they omit the business
  authorization, validation and persistence logic that a real service requires.
- Object names, system IDs, RFC destinations and hostnames throughout this repository are
  neutral placeholders (`DEV` / `QAS` / `PRD`, `EXAMPLE_RFC_*`, `example.sap.system`, `JDOE`,
  `ZSM*`). Standard SAP object names are used accurately and intentionally.
- Screenshots that could not be sanitised without losing their technical point were removed and
  replaced with written documentation.

## Contributing

A personally maintained reference. Small, focused improvements — corrections, clarifications,
additional practical patterns — are welcome via PR.

## Related Guides

| Guide | Focus |
|---|---|
| [ABAPGuide](https://github.com/serhatmercan/ABAPGuide) | ABAP language and techniques, classic to modern |
| [CDSGuide](https://github.com/serhatmercan/CDSGuide) | ABAP CDS, structured route through both generations |
| [CDS-Cookbook](https://github.com/serhatmercan/CDS-Cookbook) | CDS and AMDP pattern library |
| **GWGuide** (this repository) | SAP Gateway: SEGW and OData V2 |
| [UIGuide](https://github.com/serhatmercan/UIGuide) | SAPUI5 and Fiori control and pattern reference |
| [JSGuide](https://github.com/serhatmercan/JSGuide) | JavaScript up to senior level: language, browser, Node.js, security, performance, testing |
| [PYGuide](https://github.com/serhatmercan/PYGuide) | Python reference with verified outputs |

## Author

**Serhat Mercan** — SAP BTP & AI Technical Lead | Generative AI for SAP | ABAP & SAP Fiori/UI5

- LinkedIn: [serhat-mercan](https://www.linkedin.com/in/serhat-mercan/)
- E-mail: serhatmercan94@gmail.com
- GitHub: [serhatmercan](https://github.com/serhatmercan)

## License

MIT — see [`LICENSE`](LICENSE).

**Trademarks:** SAP, ABAP and other SAP products and services mentioned here are trademarks or registered trademarks of SAP SE or its affiliates in Germany and other countries. This is an independent project, not affiliated with or endorsed by SAP.
