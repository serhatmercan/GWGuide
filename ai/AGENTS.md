# Gateway Development Rules — compact

One line per rule. Cite rules by number (GW Rule 6.1). Apply them to new and changed classic SAP Gateway services: SEGW projects, `MPC_EXT` and `DPC_EXT` classes, OData V2. All ABAP code also follows ABAPGuide's rules (https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md).

Generated from `docs/Gateway-Development-Rules.md` and the "Find It Fast" table of `README.md` of GWGuide (https://github.com/serhatmercan/GWGuide) by `tools/build_compact_rules.py`; do not edit by hand. The rules document holds the binding text and the reasons, the cookbook files the examples. "(verify)" marks a rule with a statement that is not yet confirmed.

Scope: classic Gateway, SEGW and OData V2 only; no OData V4, RAP or service definitions and bindings. Say "function import", not "action".

Names (`zsm` stands for your namespace): project `ZSM`, service `ZSM_SRV`, generated classes `zcl_zsm_mpc(_ext)` / `zcl_zsm_dpc(_ext)` with `ts_<entity>` types, own classes `zcl_zsm_<name>`, function modules `ZSM_FM_<name>`, message class `zsm_msg`; entity types singular PascalCase, sets `<Type>Set`, value helps `<Name>VHSet`, navigation `<Source>To<Target>Nav`.

## 0 Purpose and Status
- 0.1 Treat this document as the team rule set for Gateway services
- 0.2 Apply ABAPGuide's rules to all ABAP code
- 0.3 Cite rules by number
- 0.4 Read rule examples as contextual snippets

## 1 Scope and Service Model
- 1.1 Apply these rules to existing and maintained SEGW services
- 1.2 Decide the model of a new service by CDSGuide Rule 1.5 and the landscape
- 1.3 Write OData V2 terms and syntax only
- 1.4 Label release-dependent framework behaviour; never guess it

## 2 Naming
- 2.1 Name ABAP objects by ABAPGuide Rule 2.6
- 2.2 Name the SEGW project after the namespace and the service with `_SRV` (verify)
- 2.3 Keep the generated MPC and DPC class names (verify)
- 2.4 Name entity types in singular PascalCase, entity sets `<Type>Set`, and properties in PascalCase
- 2.5 Name value-help sets `<Name>VHSet`
- 2.6 Name navigation properties `<Source>To<Target>Nav`
- 2.7 Resolve RFC destinations from the system alias; never name them in code

## 3 Model (`MPC_EXT`)
- 3.1 Change the model only in SEGW and in `MPC_EXT`; never edit the generated base classes
- 3.2 Add annotations in `DEFINE` after the call to `super` (verify)
- 3.3 Treat the creatable, updatable and deletable flags as metadata, not as security
- 3.4 Model a function import that changes data with `POST`
- 3.5 Name the components of a deep structure after the navigation properties (verify)

## 4 Data Provider (`DPC_EXT`)
- 4.1 Redefine only the methods you implement, in `DPC_EXT`
- 4.2 Keep business logic out of `DPC_EXT`; call classes that own it
- 4.3 Apply query options in the order filter, count, sort, page
- 4.4 Read keys in their internal format; treat every key as untrusted input
- 4.5 Raise a business exception for a missing entity; never return an empty one
- 4.6 Declare every expansion you resolve in `et_expanded_tech_clauses`
- 4.7 Raise `zcx_zsm_` inside; convert to `/IWBEP/CX_MGW_*` in the DPC, with the cause as `previous`

## 5 Messages and Exceptions
- 5.1 Raise the business exception for a rejected request and the technical exception for a failed system (verify)
- 5.2 Fill the message container before raising, and pass it to the exception
- 5.3 Take message texts from the message class `zsm_msg`
- 5.4 Evaluate a BAPI `RETURN` table for `E`, `A` and `X` before you treat the call as successful
- 5.5 Never leave a `CATCH` empty, and never return raw exception text

## 6 Transaction (SAP LUW)
- 6.1 Issue no `COMMIT WORK` or `ROLLBACK WORK` in CRUD methods
- 6.2 Handle several operations of a changeset through the changeset methods
- 6.3 Do not commit in a standalone request either; the framework commits it
- 6.4 Commit a remote call on its own destination, and never inside a changeset with several operations

## 7 Security
- 7.1 Check business authorization for every read and every change, in the DPC or in the class it calls
- 7.2 Take the caller's identity from `sy-uname`; never from a header, a key or the payload
- 7.3 Treat filter, sort and search values as untrusted input; never insert them into SQL text
- 7.4 Change data only through `POST`, `PUT`, `MERGE`, `PATCH` or `DELETE`, and keep the CSRF check switched on
- 7.5 Protect value helps over personal data like any other read

## 8 Media Streams
- 8.1 Take the key of a stream from the URI; treat the Slug and the MIME type as client data
- 8.2 Check content type and size against an allow-list before you store a stream
- 8.3 Return a stream with its stored MIME type, and build headers only from stored, cleaned values

## 9 `$batch`
- 9.1 Write every modifying method so that it can run as one operation of a changeset
- 9.2 Use defer mode only with `CHANGESET_PROCESS`, and set no headers there

## 10 Destinations and System Alias
- 10.1 Get the RFC destination from the framework's system-alias routing
- 10.2 Authorize before a remote call; a trusted destination passes the identity, not the authorization

## 11 Performance
- 11.1 Push `$filter`, `$orderby`, `$top` and `$skip` into the database read; use `/IWBEP/CL_MGW_DATA_UTIL` only for small, bounded sets
- 11.2 Bound every entity-set read, also when the client sends no `$top`
- 11.3 Answer `$inlinecount` and `$count` with a count on the database
- 11.4 Keep the cost of `$expand` in view: a navigation is read once per parent entity

## 12 Testing
- 12.1 Test the business logic with ABAP Unit in the classes behind the DPC
- 12.2 Keep the DPC thin, and test it end to end in the SAP Gateway Client

## 13 Quality Gates and AI Assistance
- 13.1 Release no service code that fails the syntax check, ABAP Unit or ATC
- 13.2 Claim a test or an activation only after it ran, and record it without system data
- 13.3 Let an assistant work only in a sandbox, and review generated Gateway code against this checklist

## Where to look

The files for a topic, and the rule sections that govern it. Paths are relative to the root of GWGuide. In a project that copied this file, read them under `../GWGuide/` when the guide is cloned next to the project, or under https://github.com/serhatmercan/GWGuide/blob/master/.

- The rule set: purpose, citing rules, ABAPGuide for all ABAP code: docs/Gateway-Development-Rules.md (rule section 0)
- Scope: classic Gateway vs the modern service model; the model of a new service: CLASSIC-GATEWAY-VS-MODERN-SERVICE-MODEL.md (rule section 1)
- OData V2 URIs, query options and SAP URL parameters: ODATA/README.md (rule sections 1, 11)
- SEGW data model: entity types, sets, associations, function imports, media: DATA_MODEL/README.md (rule sections 2, 3)
- Data types: `Edm.DateTime` vs `Edm.DateTimeOffset`, literals and JSON forms, decimals, amounts with `sap:unit`, conversion exits: DATA_MODEL/DataTypes.md (rule sections 3, 4)
- Model annotations in `DEFINE` and the annotation helper class: MPC_EXT/METHODS/Define.abap, MPC_EXT/METHODS/UtilClass.abap (rule section 3)
- Deep-entity types and nested component names: MPC_EXT/TYPES/Types.abap (rule section 3)
- Single-entity read: converted keys, not found: DPC_EXT/METHODS/GetEntity.abap (rule sections 4, 5)
- Entity-set read: `$filter`, `$inlinecount`, `$orderby`, `$top` / `$skip`: DPC_EXT/METHODS/GetEntitySet.abap, DPC_EXT/METHODS/RuntimeGetEntitySet.abap (rule sections 4, 11)
- `$expand` of an entity and of a collection, multi-level paths in `et_expanded_tech_clauses`: DPC_EXT/METHODS/GetExpandedEntity.abap, DPC_EXT/METHODS/GetExpandedEntitySet.abap (rule sections 4, 11)
- Create, update and delete: DPC_EXT/METHODS/CreateEntity.abap, DPC_EXT/METHODS/UpdateEntity.abap, DPC_EXT/METHODS/DeleteEntity.abap (rule sections 4, 6, 7)
- Deep create with a BAPI return-table check; header, items and details: DPC_EXT/METHODS/CreateDeepEntity.abap, MPC_EXT/TYPES/Types.abap (rule sections 3, 5, 6)
- Function imports (`EXECUTE_ACTION`), `GET` vs `POST`: DPC_EXT/METHODS/ExecuteAction.abap (rule sections 3, 7)
- Media streams: upload, download, `$value` lists: DPC_EXT/METHODS/CreateStream.abap, DPC_EXT/METHODS/GetStream.abap, DPC_EXT/METHODS/DocumentGetEntitySet.abap (rule section 8)
- Message container; business vs technical exceptions: DPC_EXT/METHODS/Exception.abap (rule section 5)
- Transaction handling (SAP LUW): local and remote calls, changesets: DPC_EXT/METHODS/UpdateEntity.abap, BATCH/README.md (rule section 6)
- `$batch` and changesets; `CHANGESET_BEGIN` / `PROCESS` / `END`, defer mode: BATCH/README.md, BATCH/Changeset.abap (rule sections 6, 9)
- RFC destinations and the system alias; routing with `;o=`, `;mo`, default alias, trusted RFC: DESTINATION/README.md, DESTINATION/Destination.abap (rule section 10)
- Caller identity and request metadata: SYSTEM/UserInfo.abap (rule section 7)
- Value helps: search helps and DDIC sources: ODATA/StandardSearchHelps.md, ODATA/ValueHelpSources.md, DPC_EXT/METHODS/GetEntitySet.abap (rule sections 2, 7)
- Administration: registration, system alias, ICF node, metadata cache, versions, SEGW Redefine, transport: ADMINISTRATION/README.md (rule sections 2, 7, 10)
- Troubleshooting: symptom, cause, tool and fix; error logs, traces, short dumps: TROUBLESHOOTING/README.md (rule sections 4, 5, 6)
- Testing, quality gates and AI assistance: docs/Gateway-Development-Rules.md (rule sections 12, 13)
