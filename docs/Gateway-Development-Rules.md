# Gateway Development Rules

> 📝 **Status:** sections 0–13 adopted. 5 statements still to be verified, marked **[verify]**.

## 0 Purpose and Status

### 0.1 Treat this document as the team rule set for Gateway services

These rules cover what GWGuide teaches: classic SAP Gateway services built in the Service Builder (SEGW), their `MPC_EXT` and `DPC_EXT` classes, and OData V2. They are numbered so that reviews can cite them instead of arguing from taste.

Facts about the Gateway framework come from SAP's documentation on help.sap.com, such as what a method does by default and who issues a commit. Where the documentation is silent, a fact may come from reading the framework's source in a sandbox system. Such a rule names the class and method it rests on and carries `VERSION-DEPENDENT` (1.4). When a rule and the documentation disagree on a fact, the documentation wins and the rule gets fixed. This is the same principle as [ABAPGuide Rule 0.1](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#01-treat-this-document-as-the-team-rule-set-for-abap-code).

A rule that rests on team practice rather than on the documentation says so: *This is a team rule.*

### 0.2 Apply ABAPGuide's rules to all ABAP code

ABAP code in this guide follows the [ABAP Development Rules](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md) of ABAPGuide. That applies to `MPC_EXT` and `DPC_EXT` methods, helper classes and the function modules a service calls. [ABAPGuide Rule 0.2](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#02-apply-the-rules-to-new-and-modified-code-in-every-abap-side-guide) names every ABAP-side guide as in scope. This document does not repeat those rules. It cites them, as in "ABAPGuide Rule 6.8", and adds only what is specific to Gateway.

CDS views that a service reads follow the [CDS Development Rules](https://github.com/serhatmercan/CDSGuide/blob/master/docs/CDS-Development-Rules.md) of CDSGuide.

### 0.3 Cite rules by number

Rule numbers stay stable, as described in [ABAPGuide Rule 0.4](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#04-cite-rules-by-number). The same conventions hold here:

- Write `Gateway Development Rules 6.1` or, inside GWGuide, short `GW Rule 6.1`.
- A changed rule keeps its number, and a new rule takes the next free number in its section.
- A withdrawn rule is marked *Withdrawn*, and its number is never reused.

### 0.4 Read rule examples as contextual snippets

Rule examples show the point and nothing more, as in [ABAPGuide Rule 0.5](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#05-read-rule-examples-as-contextual-snippets). A `DPC_EXT` example is a method body. It assumes the generated classes `zcl_zsm_mpc` and `zcl_zsm_dpc`, their `ts_<entity>` types and the generated attributes such as `mo_context`. `zsm_t_` tables and `zcl_zsm_` classes are placeholders for your own objects.

The cookbook files outside this document use the same placeholders. The prefixed names left in them are generated SEGW parameters and parameters of framework methods, which ABAPGuide Rule 2.4 keeps. For brevity, the examples call function modules and SQL directly; production code wraps them in a `zcl_zsm_` class (4.2).

---

## 1 Scope and Service Model

GWGuide covers one service model. The boundary map is [`../CLASSIC-GATEWAY-VS-MODERN-SERVICE-MODEL.md`](../CLASSIC-GATEWAY-VS-MODERN-SERVICE-MODEL.md).

### 1.1 Apply these rules to existing and maintained SEGW services

GWGuide applies to SEGW services that exist and are maintained. This includes:

- new entity sets in such a service;
- fixes and extensions to such a service;
- new SEGW services where the landscape requires them (1.2).

> **Lifecycle:** `CLASSIC BUT STILL RELEVANT`. The SEGW service model with `MPC_EXT`, `DPC_EXT` and OData V2 runs a large share of productive Fiori applications and is maintained and extended in many landscapes.

This guide makes no deprecation claim about SEGW or OData V2. Such a claim belongs to SAP's documentation for a specific release.

### 1.2 Decide the model of a new service by CDSGuide Rule 1.5 and the landscape

Whether a new service is built in SEGW or as a service binding follows [CDSGuide Rule 1.5](https://github.com/serhatmercan/CDSGuide/blob/master/docs/CDS-Development-Rules.md#15-expose-new-services-through-a-service-definition-and-a-binding) and the landscape. The release, the stack, the consumer and the existing services decide it.

Record the decision and its reason with the service, for example in the package description or the design document. A new SEGW service needs a reason, because CDSGuide Rule 1.5 is the default for new services.

This is a team rule.

### 1.3 Write OData V2 terms and syntax only

Examples, comments and messages in a SEGW service use OData V2 terms:

| Write | Do not write |
|---|---|
| function import | action, bound action |
| `$inlinecount=allpages` | `$count=true` |
| navigation property | composition |
| `search=` (passed to the provider as a search string) | `$search` |

OData V4 syntax and RAP terms in a V2 example produce code and requests that do not work. They belong to the modern service model, which is out of scope ([`../CLASSIC-GATEWAY-VS-MODERN-SERVICE-MODEL.md`](../CLASSIC-GATEWAY-VS-MODERN-SERVICE-MODEL.md)).

This is a team rule.

### 1.4 Label release-dependent framework behaviour; never guess it

Gateway behaviour can change with the `SAP_GWFND` release and support package. A statement that depends on the release carries the label `VERSION-DEPENDENT` and points to the documentation of your release:

> ⚠️ **VERSION-DEPENDENT: <feature>.** <what changes, and where to check>

A framework class or table that is not a released API carries this note:

> 📝 **Not a released API.** Verify availability and stability in your system.

A statement that could not be checked is marked **[verify]**, as in [ABAPGuide Rule 15.4](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#154-ask-the-assistant-to-list-what-it-did-not-verify). Never fill the gap with a plausible guess.

This is a team rule.

---

## 2 Naming

### 2.1 Name ABAP objects by ABAPGuide Rule 2.6

The object naming table of [ABAPGuide Rule 2.6](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#26-name-development-objects-by-the-object-naming-table) covers every ABAP object a service uses. Examples:

- helper classes `zcl_zsm_`, such as `zcl_zsm_mpc_util`;
- exception classes `zcx_zsm_`;
- the message class `zsm_msg`;
- function modules `ZSM_FM_`, such as `ZSM_FM_READ_ORDERS`;
- tables, structures and table types `zsm_t_`, `zsm_s_`, `zsm_tt_`;
- data elements `zsm_e_`.

Inside methods, names follow ABAPGuide Rules 2.1 to 2.3: no type or scope prefixes such as `lv_` or `lt_`. Names fixed by a generated signature stay as generated, according to [ABAPGuide Rule 2.4](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#24-keep-names-that-are-fixed-by-a-signature-you-do-not-own). Examples are `io_tech_request_context`, `it_key_tab`, `er_entity`, `et_entityset` and `ts_<entity>`.

Rule 2.6 has no rows for the Gateway objects. Rules 2.2 to 2.6 below add them.

### 2.2 Name the SEGW project after the namespace and the service with `_SRV`

| Object | Pattern | Example |
|---|---|---|
| SEGW project | the namespace, plus a short topic if there are several | `ZSM`, `ZSM_ORDER` |
| Service (technical name) | the project name plus `_SRV` | `ZSM_SRV`, `ZSM_ORDER_SRV` |

`zsm` is the placeholder namespace, as in ABAPGuide Rule 2.6. The Service Builder proposes the service name from the project name with the suffix `_SRV` **[verify]**. Keep that proposal, so that the project and the service can be found from each other.

This is a team rule.

### 2.3 Keep the generated MPC and DPC class names

The Service Builder generates four classes from the project name:

| Class | Example |
|---|---|
| Model provider base class | `zcl_zsm_mpc` |
| Model provider extension class | `zcl_zsm_mpc_ext` |
| Data provider base class | `zcl_zsm_dpc` |
| Data provider extension class | `zcl_zsm_dpc_ext` |

With the project `ZSM`, the generated names already match the `zcl_zsm_` row of ABAPGuide Rule 2.6. Do not rename them in the Service Builder. Other tools and colleagues expect the generated pattern **[verify: the default proposal on your release]**. The base classes are regenerated; your code lives only in the extension classes (3.1).

This is a team rule.

### 2.4 Name entity types in singular PascalCase, entity sets `<Type>Set`, and properties in PascalCase

| Object | Pattern | Example |
|---|---|---|
| Entity type | singular noun, PascalCase | `Header`, `Item` |
| Entity set | entity type + `Set` | `HeaderSet`, `ItemSet` |
| Property | its meaning in PascalCase, no ABAP field name | `OrderId`, `CreatedOn` |
| Complex type | singular noun, PascalCase | `Address` |
| Function import | verb + object, PascalCase | `ReleaseOrder` |

The consumer sees these names in every URL and in `$metadata`. A property is named after its meaning (`CreatedOn`), not after the ABAP field (`Erdat`), just as CDSGuide names element aliases (CDS Rule 2.2). Avoid abbreviations, according to ABAPGuide Rule 2.3.

Examples in this guide use the neutral entity types `Header` and `Item`.

This is a team rule.

### 2.5 Name value-help sets `<Name>VHSet`

An entity set that exists only to feed a value help ends with `VHSet`, such as `MaterialGroupVHSet` or `StatusVHSet`. Its entity type ends with `VH`, such as `MaterialGroupVH`. The suffix keeps value helps apart from business entity sets in `$metadata` and in the DPC's `CASE` on the entity set name.

This is a team rule.

### 2.6 Name navigation properties `<Source>To<Target>Nav`

A navigation property names both ends and ends with `Nav`, such as `HeaderToItemNav` or `ItemToScheduleLineNav`. Use the full entity type names, without abbreviations.

The names show the direction in every `$expand` and navigation URL:

```
GET /sap/opu/odata/sap/ZSM_SRV/HeaderSet('1')/HeaderToItemNav
GET /sap/opu/odata/sap/ZSM_SRV/HeaderSet('1')?$expand=HeaderToItemNav/ItemToScheduleLineNav
```

The component name of a deep structure follows the navigation property (3.5), so this name also appears in ABAP.

This is a team rule.

### 2.7 Resolve RFC destinations from the system alias; never name them in code

A DPC that calls another system determines the RFC destination from the service's system alias. It never uses a constant, and never maps `sy-sysid` to a destination name. This is [ABAPGuide Rule 8.5](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#85-never-hard-code-credentials-hosts-or-destinations) applied to Gateway.

The cookbook file [`../DESTINATION/Destination.abap`](../DESTINATION/Destination.abap) shows three examples; only Example 2 is live code, Examples 1 and 3 are commented out as counter-examples:

- Example 1 reads the Gateway configuration tables directly and names a service in code. It is an anti-pattern outside diagnostics. The tables are not a released API.
- Example 3 derives the destination from `sy-sysid`. It is an anti-pattern under ABAPGuide Rule 8.5.
- Use Example 2.

Section 10 covers what the DPC does with the destination.

---

## 3 Model (`MPC_EXT`)

### 3.1 Change the model only in SEGW and in `MPC_EXT`; never edit the generated base classes

SAP's documentation says that the logic in the base classes is overwritten every time the project is regenerated. Your code in the extension classes is not overwritten ([ABAP Classes](https://help.sap.com/doc/saphelp_nw74/7.4.16/en-us/63/4e22518bc72214e10000000a44176d/content.htm)). So:

- model entity types, properties, associations and function imports in the Service Builder;
- add what the Service Builder cannot express in `DEFINE` of `zcl_zsm_mpc_ext`;
- write runtime code only in `zcl_zsm_dpc_ext` (4.1).

A change to `zcl_zsm_mpc` or `zcl_zsm_dpc` is lost at the next generation, without a warning.

### 3.2 Add annotations in `DEFINE` after the call to `super`

Redefine `DEFINE` in `zcl_zsm_mpc_ext` and call `super->define( )` first. The generated model exists only after that call. Then add labels, semantics, filter restrictions and value-help annotations.

```abap
" ✅ the generated model first, then the additions
METHOD define.
  super->define( ).

  model->get_entity_type( 'Header' )->get_property( 'CreatedOn' )->set_label_from_text_element(
    iv_text_element_symbol = '001'
    io_object_ref          = me ).
ENDMETHOD.
```

Take labels from text symbols or from the data element, never from a literal: labels are user-facing text ([ABAPGuide Rule 4.2](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#42-keep-user-facing-text-out-of-literals)). The model methods used here and in [`../MPC_EXT/METHODS/Define.abap`](../MPC_EXT/METHODS/Define.abap) and [`../MPC_EXT/METHODS/UtilClass.abap`](../MPC_EXT/METHODS/UtilClass.abap), `set_label_from_text_element( )` among them, were activated in Standard ABAP (SAP_BASIS 758 SP03). Check their names and parameters on other releases **[verify: other releases]**.

This is a team rule.

### 3.3 Treat the creatable, updatable and deletable flags as metadata, not as security

`set_creatable( )`, `set_updatable( )` and `set_deletable( )` shape `$metadata` and what a Fiori UI offers. They do not stop a direct HTTP request to the service. An unimplemented `DELETE_ENTITY` raises an error by default, but that only means "not implemented", not "not allowed".

Enforce business authorization in the DPC or in the unit it calls ([ABAPGuide Rule 8.1](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#81-check-authorization-wherever-business-data-is-read-or-changed-and-evaluate-sy-subrc)). Examples mark the place and invent no authorization object ([ABAPGuide Rule 8.2](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#82-in-guide-examples-mark-where-the-check-belongs-never-invent-an-authorization-object)):

```abap
" <-- BUSINESS AUTHORIZATION CHECK BELONGS HERE.
```

Section 7 covers security in full.

### 3.4 Model a function import that changes data with `POST`

A function import has an HTTP method in the model. Use `GET` only for a function import that reads. Use `POST` for one that changes data.

`GET` is defined as safe in HTTP. Browsers, proxies and the UI may repeat or prefetch it. Gateway requires a CSRF token only for modifying HTTP methods, so a changing `GET` also escapes the CSRF check. Rule 7.4 gives the source this rests on.

This is a team rule.

### 3.5 Name the components of a deep structure after the navigation properties

A deep insert (`CREATE_DEEP_ENTITY`) and a deep read (`GET_EXPANDED_ENTITY`, `GET_EXPANDED_ENTITYSET`) exchange nested ABAP structures. The framework matches a table component to a navigation property by its name **[verify]**. Declare the deep type in `zcl_zsm_mpc_ext` with the navigation property name as the component name:

```abap
" ✅ the component name equals the navigation property HeaderToItemNav
TYPES: BEGIN OF ts_header_deep.
         INCLUDE TYPE ts_header.
TYPES:   headertoitemnav TYPE STANDARD TABLE OF ts_item WITH DEFAULT KEY,
       END OF ts_header_deep.
```

A component with another name stays empty, without an error. This is the most frequent cause of a deep insert "that loses its items". The cookbook file is [`../MPC_EXT/TYPES/Types.abap`](../MPC_EXT/TYPES/Types.abap).

---

## 4 Data Provider (`DPC_EXT`)

### 4.1 Redefine only the methods you implement, in `DPC_EXT`

Redefine a CRUD, query, stream or function-import method in `zcl_zsm_dpc_ext`. Leave every method you do not implement as generated. A generated method that is not redefined answers with a "not implemented" error. That is the correct answer for an operation the service does not offer.

In the source read for these rules, two layers produce that error:

- The per-entity-set methods of the generated `zcl_zsm_dpc`, such as `HEADERSET_DELETE_ENTITY`, raise `/IWBEP/CX_MGW_NOT_IMPL_EXC` with the text ID `METHOD_NOT_IMPLEMENTED`. This class is a subclass of `/IWBEP/CX_MGW_TECH_EXCEPTION`, and its HTTP status defaults to 501.
- The interface methods of the superclass `/IWBEP/CL_MGW_ABS_DATA`, such as `CREATE_ENTITY` or `CHANGESET_PROCESS`, raise `/IWBEP/CX_MGW_TECH_EXCEPTION` with the same text ID. That HTTP status defaults to 500 (5.1).

> ⚠️ **VERSION-DEPENDENT: not-implemented exceptions.** Read in the source of one sandbox release. Check the generated `zcl_zsm_dpc` of your own service.

Call `super` only when you want the generated behaviour, for example the generated `GET_ENTITYSET` of a value help that reads a DDIC search help. Do not call `super` and then discard its result.

This is a team rule.

### 4.2 Keep business logic out of `DPC_EXT`; call classes that own it

A `DPC_EXT` method does Gateway work:

- read keys, query options and the payload;
- call the business logic;
- map the result to the entity type;
- convert errors (4.7).

The business logic lives in `zcl_zsm_` classes behind interfaces, which ABAP Unit can test without the Gateway framework. This is [ABAPGuide Rule 5.1](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#51-write-new-logic-in-classes-wrap-function-modules-and-bapis) and [Rule 5.4](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#54-depend-on-interfaces-and-receive-dependencies-through-the-constructor) applied to the DPC. Function modules and BAPIs are called through such a class, too.

```abap
" ✅ the DPC maps; the class decides
METHOD headerset_get_entity.
  DATA header_key TYPE zcl_zsm_mpc=>ts_header.
  io_tech_request_context->get_converted_keys( IMPORTING es_key_values = header_key ).
  er_entity = CORRESPONDING #( order_reader->read( header_key-order_id ) ).
ENDMETHOD.
```

This is a team rule.

### 4.3 Apply query options in the order filter, count, sort, page

In a `GET_ENTITYSET` that reads its own data, apply the options in this order:

1. `$filter`
2. `$inlinecount`
3. `$orderby`
4. `$top` and `$skip`

Count before paging, or the count is the page size. Sort before paging, or the sort is local to the page and every page looks sorted while the whole set is not.

Push `$filter`, `$top` and `$skip` into the database read where the data source allows it, instead of reading everything and cutting in ABAP. The cookbook file [`../DPC_EXT/METHODS/GetEntitySet.abap`](../DPC_EXT/METHODS/GetEntitySet.abap) shows the order with `/IWBEP/CL_MGW_DATA_UTIL`.

This is a team rule.

### 4.4 Read keys in their internal format; treat every key as untrusted input

`io_tech_request_context->get_converted_keys( )` fills a key structure and converts each key inbound, according to its property in the model, for example through the conversion exit of the data element. A property flagged for no conversion is copied unchanged. `get_keys( )` returns the name-value pairs of the request without any conversion. Use the converted keys for database reads, for example a material number stored with leading zeros.

On a navigation request whose target differs from its source, both methods return nothing. Read the source keys there instead.

> ⚠️ **VERSION-DEPENDENT: key conversion.** Read in the source of `/IWBEP/CL_MGW_REQUEST` and `/IWBEP/CL_MGW_REQ_KEY_CONVERT` on one sandbox release.
>
> 📝 **Not a released API.** Verify availability and stability in your system.

A key in the URL is chosen by the caller and can be enumerated. Check that it exists, and check the caller's authorization for this object, before returning or changing data (3.3).

This is a team rule.

### 4.5 Raise a business exception for a missing entity; never return an empty one

When `GET_ENTITY` or `GET_STREAM` finds nothing, raise `/IWBEP/CX_MGW_BUSI_EXCEPTION` with a message that names the key. An empty `er_entity` returns HTTP 200 with empty content, and a Fiori object page then shows an empty screen without an explanation.

OData V2 expects HTTP 404 for a missing resource. `/IWBEP/CX_MGW_BUSI_EXCEPTION` has the attribute `HTTP_STATUS_CODE`, and the class documentation points to the constants `CS_HTTP_STATUS_CODES` for the supported values ([/IWBEP/CX_MGW_BUSI_EXCEPTION](https://help.sap.com/doc/saphelp_ssb/1.0/en-US/af/b714c925b24a5e9740d19283956ae3/content.htm)). In the source read for these rules, the constants are named `GCS_HTTP_STATUS_CODES`, with `not_found` for 404.

> ⚠️ **VERSION-DEPENDENT: HTTP status constants.** Which status codes the class offers depends on the release. Check the constants of the class in your system before you set one.

### 4.6 Declare every expansion you resolve in `et_expanded_tech_clauses`

A redefined `GET_EXPANDED_ENTITY` or `GET_EXPANDED_ENTITYSET` that resolves an `$expand` itself must report it in `et_expanded_tech_clauses`. Each entry is an expand path written with the technical (ABAP) names of the navigation properties, such as `HEADERTOITEMNAV`.

The framework builds an expand tree from these entries and marks the matching branches as handled. Every branch that is not marked is read again through the navigation's own methods, one call per entity, and fills the deep structure a second time. The older parameter `et_expanded_clauses` takes external names and is marked obsolete in the framework's code.

> ⚠️ **VERSION-DEPENDENT: expand handling.** Read in the source of `/IWBEP/CL_MGW_ABS_DATA` and `/IWBEP/CL_MGW_EXPAND_NODE` on one sandbox release.

Resolve an expansion yourself only when one read is clearly cheaper than the framework's calls per entity. Otherwise leave `$expand` to the framework.

This is a team rule.

### 4.7 Raise `zcx_zsm_` inside; convert to `/IWBEP/CX_MGW_*` in the DPC, with the cause as `previous`

The business logic raises exceptions of its own hierarchy below `zcx_zsm_`, according to [ABAPGuide Rule 6.2](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#62-build-your-own-exception-hierarchy-below-zcx_zsm_). It knows nothing about Gateway, so ABAP Unit can test it.

The DPC catches them at the boundary and raises the Gateway exception that matches (5.1). It keeps the original as `previous`, according to [ABAPGuide Rule 6.8](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#68-keep-the-cause-when-converting-an-exception-pass-it-as-previous). The constructors of `/IWBEP/CX_MGW_BUSI_EXCEPTION` and `/IWBEP/CX_MGW_TECH_EXCEPTION` both have the optional parameter `previous` and pass it to their common superclass `/IWBEP/CX_MGW_BASE_EXCEPTION`.

SAP's documentation says that each exception of the exception chain is mapped to an error detail entry of the response ([Error Response Control for Backend Data Provider](https://help.sap.com/doc/saphelp_ssb/1.0/en-US/91/76cadd9a784baeab108d61f54e2601/content.htm)). The framework's code confirms it (5.5): each entry carries the text of one exception and its class name. A `zcx_zsm_` exception takes its text from `zsm_msg` (ABAPGuide Rule 6.4), which is written for users, so it may appear there. An unexpected system exception may not; see 5.5.

```abap
" ✅ own exception inside, Gateway exception at the boundary
TRY.
    er_entity = CORRESPONDING #( order_reader->read( order_id ) ).
  CATCH zcx_zsm_order_not_found INTO DATA(not_found).
    DATA(message_container) = mo_context->get_message_container( ).
    message_container->add_message( iv_msg_type   = 'E'
                                    iv_msg_id     = 'ZSM_MSG'
                                    iv_msg_number = '001'
                                    iv_msg_v1     = CONV #( order_id ) ).
    RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
      message_container = message_container
      http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-not_found
      previous          = not_found ).
ENDTRY.

" ❌ the business class raises a Gateway exception: it now depends on Gateway
METHOD zif_zsm_order_reader~read.
  RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception( ).
ENDMETHOD.
```

This is a team rule.

---

## 5 Messages and Exceptions

The cookbook file [`../DPC_EXT/METHODS/Exception.abap`](../DPC_EXT/METHODS/Exception.abap) shows the patterns of this section.

### 5.1 Raise the business exception for a rejected request and the technical exception for a failed system

| Situation | Exception |
|---|---|
| The request is wrong or the business rejects it: missing key, not found, validation failed, BAPI returned an error | `/IWBEP/CX_MGW_BUSI_EXCEPTION` |
| The system could not do its job: destination not reachable, RFC communication failure, unexpected runtime error | `/IWBEP/CX_MGW_TECH_EXCEPTION` |

SAP's documentation defines business errors through `/IWBEP/CX_MGW_BUSI_EXCEPTION` and technical errors through `/IWBEP/CX_MGW_TECH_EXCEPTION`, or subclasses of them ([Error Response Control for Backend Data Provider](https://help.sap.com/doc/saphelp_ssb/1.0/en-US/91/76cadd9a784baeab108d61f54e2601/content.htm)). The business exception leads to a client error (4xx) and the technical one to a server error (5xx).

In the source read for these rules:

- The constructor of `/IWBEP/CX_MGW_TECH_EXCEPTION` sets `http_status_code` to 500 when none is given.
- `/IWBEP/CX_MGW_BUSI_EXCEPTION` has no default. Its status stays empty in the exception and in the error header passed on by the backend. Which status the consumer finally receives is decided later, on the hub side **[verify: the HTTP status of a business exception raised without `http_status_code` on your release]**.

So pass `http_status_code` from the class's `gcs_http_status_codes` whenever you raise the business exception, such as `not_found` (4.5) or `bad_request`. Do not rely on a default.

> ⚠️ **VERSION-DEPENDENT: status code defaults.** Read in the constructors of both classes on one sandbox release.

Monitoring, alerts, client retries and support depend on the difference. Do not report a system failure as a business error, or the reverse.

### 5.2 Fill the message container before raising, and pass it to the exception

Add the messages to the message container (`mo_context->get_message_container( )`), then raise with `message_container`. When a message container is used, the message text of the error response is the leading message of the container. Without a container, it is the exception text ([/IWBEP/CX_MGW_BUSI_EXCEPTION](https://help.sap.com/doc/saphelp_ssb/1.0/en-US/af/b714c925b24a5e9740d19283956ae3/content.htm)). The error code is the T100 message class and number of the error message ([Error Response Control for Backend Data Provider](https://help.sap.com/doc/saphelp_ssb/1.0/en-US/91/76cadd9a784baeab108d61f54e2601/content.htm)).

An exception raised without messages tells the consumer nothing about the real reason.

```abap
" ✅
message_container->add_messages_from_bapi( it_bapi_messages = bapi_messages ).
RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
  message_container = message_container
  http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).

" ❌ the consumer sees a generic error
RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception( ).
```

### 5.3 Take message texts from the message class `zsm_msg`

Add messages with `add_message( )` and a message of `zsm_msg`, not with `add_message_text_only( )` and a literal. A message class text is translatable and has placeholders. This is [ABAPGuide Rule 6.4](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#64-take-exception-texts-from-a-message-class-through-the-t100-interfaces) and Rule 4.2 applied to the message container.

`iv_msg_id` takes the message class and `iv_msg_number` the number. Free text in `iv_msg_id` is cut to the field length and produces a meaningless message.

This is a team rule.

### 5.4 Evaluate a BAPI `RETURN` table for `E`, `A` and `X` before you treat the call as successful

Pass all messages to the container, including success, warning and information messages, so that the UI can show them. Then decide: a message of type `E` (error) or `A` (abort) means failure. Treat `X` as a failure too, as a defensive check, according to [ABAPGuide Rule 6.9](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#69-turn-sy-subrc-and-bapi-return-tables-into-exceptions-at-the-boundary). Checking only `E` misses aborts.

Only after this check may the operation count as successful, and only then may a remote commit happen where 6.4 allows one.

```abap
" ✅
IF line_exists( bapi_messages[ type = 'E' ] )
OR line_exists( bapi_messages[ type = 'A' ] )
OR line_exists( bapi_messages[ type = 'X' ] ).
  RAISE EXCEPTION NEW /iwbep/cx_mgw_busi_exception(
    message_container = message_container
    http_status_code  = /iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-bad_request ).
ENDIF.
```

### 5.5 Never leave a `CATCH` empty, and never return raw exception text

An empty `CATCH` in a DPC turns a failure into HTTP 200 with empty content. The UI then shows "no data" instead of an error ([ABAPGuide Rule 6.7](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#67-never-leave-a-catch-block-empty)). Detecting an error and only logging it is the same mistake: if you do not raise, the consumer believes the operation succeeded.

The text of an unexpected exception (`get_text( )` of a `CX_ROOT` instance) can show program, table and field names. Do not put it into the message container. Return a message the user can act on ([ABAPGuide Rule 8.8](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#88-log-no-secrets-and-no-personal-data-beyond-what-the-purpose-needs)).

Every exception of the chain is mapped to an error detail of the response (4.7). In the source read for these rules, `/IWBEP/CL_MGW_HANDLER_UTIL=>HANDLE_EXCEPTION` follows `previous` to the end of the chain. For each exception it adds a detail with `get_text( )` and the exception's class name, whatever the class. So a system exception such as `CX_SY_OPEN_SQL_DB` passed as `previous` sends its text and its class name to the consumer. Therefore:

- write the unexpected exception to the application log, with its text;
- raise `/IWBEP/CX_MGW_TECH_EXCEPTION` with a safe message and **without** the system exception as `previous`.

This limits [ABAPGuide Rule 6.8](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#68-keep-the-cause-when-converting-an-exception-pass-it-as-previous) at the Gateway boundary: the cause is kept in the log, not in the chain. Own `zcx_zsm_` exceptions keep travelling as `previous` (4.7).

> ⚠️ **VERSION-DEPENDENT: error details from the exception chain.** Read in the source of one sandbox release.
>
> 📝 **Not a released API.** Verify availability and stability in your system.

This is a team rule.

---

## 6 Transaction (SAP LUW)

A modifying OData request changes data in one SAP LUW. [ABAPGuide Rule 7.10](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#710-let-the-top-level-caller-own-the-transaction-reusable-units-never-commit-work) gives the transaction to the top-level caller. In a Gateway service, the framework is that caller for every modifying request: for each changeset (6.1) and for each standalone request (6.3). Rule 7.10 applies without an exception.

The root README section [`../README.md#transaction-handling-sap-luw`](../README.md#transaction-handling-sap-luw) explains the background.

### 6.1 Issue no `COMMIT WORK` or `ROLLBACK WORK` in CRUD methods

SAP's documentation for `/IWBEP/IF_MGW_APPL_SRV_RUNTIME` says ([/IWBEP/IF_MGW_APPL_SRV_RUNTIME](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/05/fb2651c294256ee10000000a445394/content.htm), [$batch Processing](https://help.sap.com/doc/saphelp_nw74/7.4.16/en-us/94/a126519eff236ee10000000a445394/content.htm)):

- a provider must not issue `COMMIT WORK` or `ROLLBACK WORK` while a changeset is processed, or the framework abandons the changeset;
- the framework checks for such calls and ends batch processing with a short dump;
- the framework issues `COMMIT WORK` at the end of `CHANGESET_END`;
- if a changeset holds only one operation, the check is switched off.

So `CREATE_ENTITY`, `UPDATE_ENTITY`, `DELETE_ENTITY`, `CREATE_DEEP_ENTITY`, `CREATE_STREAM` and `EXECUTE_ACTION` change data and do not commit, in a changeset and in a standalone request (6.3). The same holds for BAPIs called locally: do not call `BAPI_TRANSACTION_COMMIT` in these methods. [ABAPGuide Rule 7.10](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#710-let-the-top-level-caller-own-the-transaction-reusable-units-never-commit-work) is confirmed here: the framework owns the transaction.

The commit check runs only during changeset processing, and is switched off for a single operation. A standalone request has no check at all (6.3). That explains why a commit in a CRUD method seems to work in tests. It breaks the first time the method runs in a changeset with two operations.

> ⚠️ **VERSION-DEPENDENT: commit check during changesets.** According to the documentation, the check is active from `CHANGESET_BEGIN` until before `CHANGESET_END` from SAP Gateway 2.0 SP 07 onwards. It also names an SAP Note for SP 06. Check the documentation of your `SAP_GWFND` release.

### 6.2 Handle several operations of a changeset through the changeset methods

The default `CHANGESET_BEGIN` allows only one operation per changeset, to keep it consistent. A service that accepts several modifying operations in one changeset must do two things ([/IWBEP/IF_MGW_APPL_SRV_RUNTIME](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/05/fb2651c294256ee10000000a445394/content.htm)):

1. Redefine `CHANGESET_BEGIN`, and check that the requested combination of operations can run as one unit.
2. Either let each operation change data without a commit (6.1), or collect the operations and write them in `CHANGESET_END` or in `CHANGESET_PROCESS` (defer mode).

A commit or rollback in `CHANGESET_END` itself is allowed, for example to reuse a component that commits on its own. The framework commits at the end of the method.

In the source read for these rules, the default `CHANGESET_BEGIN` of `/IWBEP/CL_MGW_ABS_DATA` also runs `SET UPDATE TASK LOCAL` and switches defer mode off, and its `CHANGESET_END` is empty. After the DPC's `CHANGESET_END`, the framework issues `COMMIT WORK`, or `ROLLBACK WORK` if an operation of the changeset failed. Check this in the source of your release (1.4).

> ⚠️ **VERSION-DEPENDENT: defer mode.** `CHANGESET_PROCESS` and the defer mode parameter `CV_DEFER_MODE` are documented from SAP Gateway 2.0 SP 09 onwards. Check the documentation of your release.

Redefine `CHANGESET_BEGIN` only when a consumer needs several operations in one changeset. The default protects the data. This is a team rule.

### 6.3 Do not commit in a standalone request either; the framework commits it

*Changed rule.* This rule first allowed a commit in a standalone request, pending verification. The framework's source settles the question: the framework commits a standalone request itself.

In the source read for these rules, `/IWBEP/CL_MGW_LOCAL_HANDLER` processes a standalone, non-`$batch` request like this:

- It calls the DPC's create, update, delete or function-import method directly. `CHANGESET_BEGIN` and `CHANGESET_END` of the DPC are called only for the operations of a `$batch` changeset, so a redefinition of them does not run for a standalone request.
- When the request ends without an exception and is not part of a `$batch`, `FINALIZE_REQUEST` issues `COMMIT WORK`. This covers create, update, delete, deep insert, media create and function imports.
- When the request ends with an exception, the framework does not commit, and none of the layers read issues `ROLLBACK WORK`. This covers `FINALIZE_REQUEST` and the RFC function module `/IWBEP/FM_MGW_CREATE_ENTITY`, which the hub calls; the only rollback there covers a failed store of an idempotent result.
- The ABAP keyword documentation says that an ICF server program commits the database before each response is sent ([Database Commit](https://help.sap.com/doc/abapdocu_752_index_htm/7.52/en-US/abendb_commit.htm)). So treat direct database changes made before the exception as committed. Function modules registered in the update task do not run, because only `COMMIT WORK` starts them.

So a CRUD method never commits, in a standalone request as in a changeset (6.1). A failed request must leave nothing behind:

- run every check, including 5.4, before the first change;
- raise as soon as a check fails;
- write through the business class, which can register its changes in the update task instead of writing directly.

The cookbook file [`../DPC_EXT/METHODS/CreateDeepEntity.abap`](../DPC_EXT/METHODS/CreateDeepEntity.abap) shows a create without a commit; [`../DPC_EXT/METHODS/UpdateEntity.abap`](../DPC_EXT/METHODS/UpdateEntity.abap) commits only on its remote branch (6.4).

> ⚠️ **VERSION-DEPENDENT: commit of a standalone request.** Read in the source of `/IWBEP/CL_MGW_LOCAL_HANDLER` on one sandbox release. Check the request processing of your `SAP_GWFND` release before you rely on it.
>
> 📝 **Not a released API.** Verify availability and stability in your system.

[ABAPGuide Rule 7.10](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#710-let-the-top-level-caller-own-the-transaction-reusable-units-never-commit-work) applies to every Gateway request without an exception.

### 6.4 Commit a remote call on its own destination, and never inside a changeset with several operations

A function module called with `DESTINATION` runs in its own LUW on the target system. The framework's commit in the calling system does not reach that LUW. A BAPI called remotely is therefore closed with `BAPI_TRANSACTION_COMMIT` or `BAPI_TRANSACTION_ROLLBACK` on the same destination, according to [ABAPGuide Rule 7.11](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#711-close-bapi-calls-with-bapi_transaction_commit-or-bapi_transaction_rollback). A call without a destination, or in an embedded deployment, shares the local LUW and follows 6.1.

The framework's commit (6.1, 6.3) does not reach the other system, so the remote commit is the only exception to "never commit" in this section. Inside a changeset with several operations it would break the all-or-nothing promise, because a later failure cannot undo the remote change. So a remote commit is limited:

- a standalone request only;
- after the check of 5.4 has passed;
- under the banner `" STANDALONE REQUEST ONLY - DO NOT COPY INTO CHANGESET PROCESSING`.

A changeset with several remote changes needs a design of its own, for example collecting the operations and writing them in one remote call in `CHANGESET_END` (6.2).

This is a team rule.

---

## 7 Security

Gateway authenticates the caller and checks that the user may start the service. In the source read for these rules, the RFC entry point `/IWBEP/FM_MGW_CREATE_ENTITY` runs `" authority check on the service doc name` before it calls the DPC. That check covers the service, not the business object. Whether this user may read or change this order is decided in the DPC or in the classes it calls.

> ⚠️ **VERSION-DEPENDENT: service authorization check.** Read in the source of one sandbox release.

### 7.1 Check business authorization for every read and every change, in the DPC or in the class it calls

[ABAPGuide Rule 8.1](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#81-check-authorization-wherever-business-data-is-read-or-changed-and-evaluate-sy-subrc) and [ABAPGuide Rule 8.13](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#813-check-business-authorizations-in-every-http-handler-and-store-no-logon-data-in-a-service) apply to every DPC method that returns or changes business data:

- `GET_ENTITY`, `GET_ENTITYSET` and the navigation reads behind `$expand`;
- `GET_STREAM` and the other stream methods (section 8);
- create, update and delete methods, and function imports;
- value-help entity sets (7.5).

Check after the key is read (4.4) and before data leaves or changes. Examples mark the place and invent no authorization object ([ABAPGuide Rule 8.2](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#82-in-guide-examples-mark-where-the-check-belongs-never-invent-an-authorization-object)). Put the check behind an interface so that ABAP Unit can replace it ([ABAPGuide Rule 8.17](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#817-put-authorization-checks-behind-an-interface-test-the-business-logic-with-a-double-and-the-check-with-the-abap-unit-authorization-test-environment)).

```abap
" ✅ key, then authorization, then data
METHOD headerset_get_entity.
  DATA header_key TYPE zcl_zsm_mpc=>ts_header.
  io_tech_request_context->get_converted_keys( IMPORTING es_key_values = header_key ).

  " <-- BUSINESS AUTHORIZATION CHECK BELONGS HERE.

  er_entity = CORRESPONDING #( order_reader->read( header_key-order_id ) ).
ENDMETHOD.
```

A model flag does not replace this check (3.3). This is a team rule.

### 7.2 Take the caller's identity from `sy-uname`; never from a header, a key or the payload

The request runs under the authenticated user, and `sy-uname` names that user. HTTP headers, URI keys and payload fields are written by the client. Never use them to decide who the caller is, whose data is shown, or what goes into a "changed by" field. Read headers only for correlation and diagnostics.

The cookbook file [`../SYSTEM/UserInfo.abap`](../SYSTEM/UserInfo.abap) shows both cases. This is a team rule.

### 7.3 Treat filter, sort and search values as untrusted input; never insert them into SQL text

`$filter`, `$orderby` and the `search` string come from the client, just like the keys (4.4). Read the filter through the filter object `io_tech_request_context->get_filter( )`:

- Use `get_filter_select_options( )` and pass the ranges to `IN` conditions in ABAP SQL.
- Do not paste `get_filter_string( )` or a search string into a dynamic `WHERE` clause.
- Map every property name from `$orderby` to a fixed list of field names before you build a dynamic `ORDER BY`.

This is [ABAPGuide Rule 8.4](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#84-build-dynamic-sql-and-other-dynamic-tokens-only-from-validated-input) applied to query options.

The filter interface `/IWBEP/IF_MGW_REQ_FILTER` documents a trap in its method `CONVERT_SELECT_OPTION`. When a conversion finds no matching value, the range comes back empty and `ev_no_matching_values_found` is set. An empty range in `WHERE field IN range` selects every row. Check the flag and return an empty result.

> ⚠️ **VERSION-DEPENDENT: filter object methods.** Read in the source of `/IWBEP/IF_MGW_REQ_FILTER` on one sandbox release.

### 7.4 Change data only through `POST`, `PUT`, `MERGE`, `PATCH` or `DELETE`, and keep the CSRF check switched on

In the source read for these rules, `/IWFND/CL_SODATA_HTTP_HANDLER` checks the CSRF token in its method `PROCESS_MICRO_HUB_REQUEST_17` as follows:

- For `POST`, `PUT`, `PATCH`, `MERGE` and `DELETE`, a missing or invalid token ends the request with HTTP 403.
- For `GET`, the token is validated only when the client sends one. A `GET` without a token passes.
- The ICF service parameter `~CHECK_CSRF_TOKEN` with the value `0` switches the check off.

So a function import modelled with `GET` that changes data is open to cross-site request forgery. The framework also commits after every successful function import (6.3), whatever its HTTP method. This settles 3.4: model a changing function import with `POST`.

Never switch the CSRF check off for a service that changes data. Consumers fetch the token with `X-CSRF-Token: Fetch` and send it with every modifying request; [`../BATCH/README.md`](../BATCH/README.md) shows it for `$batch`.

> ⚠️ **VERSION-DEPENDENT: CSRF handling.** Read in the source of one sandbox release; the class has older variants of the method. Check the request processing of your `SAP_GWFND` release.
>
> 📝 **Not a released API.** Verify availability and stability in your system.

### 7.5 Protect value helps over personal data like any other read

A value-help entity set (2.5) is a read of business data. A set over users, employees, business partners or customers lists personal data to every user of the service unless it is restricted. For such a set:

- check authorization as in 7.1;
- return only the fields the selection needs, such as the ID and the name, and no address or contact data ([ABAPGuide Rule 8.8](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#88-log-no-secrets-and-no-personal-data-beyond-what-the-purpose-needs));
- require a filter or a search string, and bound the result (11.2).

The value-help sources of this guide are listed in [`../ODATA/ValueHelpSources.md`](../ODATA/ValueHelpSources.md). This is a team rule.

---

## 8 Media Streams

A media entity type carries a binary, such as a PDF or an image, next to its properties. SAP's documentation for `/IWBEP/IF_MGW_APPL_SRV_RUNTIME` describes the methods ([/IWBEP/IF_MGW_APPL_SRV_RUNTIME](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/05/fb2651c294256ee10000000a445394/content.htm)):

- `CREATE_STREAM` creates the media resource and its media link entry;
- the `Slug` header, defined by the Atom publishing protocol, is passed in `IV_SLUG` as a hint for storing the binary;
- `IS_MEDIA_RESOURCE` carries the content type and the binary;
- `GET_STREAM` returns the binary and its MIME type in `ER_STREAM`.

The cookbook files are [`../DPC_EXT/METHODS/CreateStream.abap`](../DPC_EXT/METHODS/CreateStream.abap) and [`../DPC_EXT/METHODS/GetStream.abap`](../DPC_EXT/METHODS/GetStream.abap). The model side is described in [`../DATA_MODEL/README.md`](../DATA_MODEL/README.md).

### 8.1 Take the key of a stream from the URI; treat the Slug and the MIME type as client data

In the source read for these rules, `/IWBEP/CL_MGW_ABS_DATA` takes the Slug unchanged from the request (`READ TABLE ls_request_context-parameters WITH KEY name = gcs_parameters-slug`). The MIME type in `IS_MEDIA_RESOURCE` is the content type the client declared. Neither is checked against anything.

So:

- the business object a stream belongs to comes from the URI key (4.4), never from the Slug;
- the owner of a stream is `sy-uname` (7.2), never a Slug value;
- a file name from the Slug is cut to a maximum length, freed of path separators and control characters, and stored only as a display name.

> ⚠️ **VERSION-DEPENDENT: Slug handling.** Read in the source of one sandbox release.

This is a team rule.

### 8.2 Check content type and size against an allow-list before you store a stream

The framework checks almost nothing. In the source read for these rules, only the stream update path in `/IWBEP/IF_MGW_CORE_SRV_RUNTIME~UPDATE_ENTITY` of `/IWBEP/CL_MGW_ABS_DATA` refuses an empty MIME type, with HTTP 400 (`mime_type_missing`). The create path passes the declared type on unchecked, and no path compares the binary with its declared type.

Before storing, check in `CREATE_STREAM` and `UPDATE_STREAM`:

- the MIME type against a list of allowed types for this entity set;
- the size of `is_media_resource-value` (`xstrlen( )`) against a maximum;
- where the content matters, the first bytes of the binary against the declared type.

Reject a wrong type with `/iwbep/cx_mgw_busi_exception=>gcs_http_status_codes-unsupported_media_type` (415) and other violations with `bad_request` (5.1).

This is a team rule.

### 8.3 Return a stream with its stored MIME type, and build headers only from stored, cleaned values

`GET_STREAM` returns the MIME type that was stored with the binary, not one derived from the request. A file name for the download goes into a `Content-Disposition` header. Build it only from the stored and cleaned name (8.1), and never copy a request value into a response header.

Headers are set with `/iwbep/if_mgw_conv_srv_runtime~set_header( )`. In the source read, this method does nothing in defer mode except mark the call as not allowed (9.2).

`GET_STREAM` is the classic place of an insecure direct object reference: the key comes from the URI and can be enumerated. Check authorization as in 7.1.

> ⚠️ **VERSION-DEPENDENT: response headers of a stream.** Read in the source of `/IWBEP/CL_MGW_ABS_DATA` on one sandbox release.

This is a team rule.

---

## 9 `$batch`

A `$batch` request bundles several operations in one HTTP request; SAP's feature overview lists batch handling from SAP Gateway 2.0 SP 04 ([OData in SAP Gateway - Feature Overview](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/97/422751c639276ee10000000a445394/content.htm)). Modifying operations in a changeset form one unit; their transaction rules are 6.1 and 6.2. The request format is described in [`../BATCH/README.md`](../BATCH/README.md).

> ⚠️ **VERSION-DEPENDENT: batch features.** The feature overview names the support package of each feature. Check the documentation of your release.

### 9.1 Write every modifying method so that it can run as one operation of a changeset

UI5 batches its requests unless batching is switched off, so every create, update and delete method runs in a changeset sooner or later. Write it for that case:

- no commit and no rollback (6.1);
- all checks before the first change (6.3);
- no assumption that it is the only operation of the request;
- no request state in attributes of `zcl_zsm_dpc_ext` that a later operation of the same `$batch` could read by mistake.

This is a team rule.

### 9.2 Use defer mode only with `CHANGESET_PROCESS`, and set no headers there

Defer mode lets the provider collect the operations of a changeset and process them together in `CHANGESET_PROCESS` (6.2). SAP's documentation says that `CHANGESET_PROCESS` returns one result per operation, and that `SET_ETAG` and `SET_HEADERS` must not be called in it ([/IWBEP/IF_MGW_APPL_SRV_RUNTIME](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/05/fb2651c294256ee10000000a445394/content.htm)). In the source read, `set_header( )` in defer mode stores nothing and marks the call as not allowed.

Switch defer mode on in `CHANGESET_BEGIN` only when `CHANGESET_PROCESS` is redefined. A missing redefinition answers with "not implemented" (4.1).

> ⚠️ **VERSION-DEPENDENT: defer mode.** Documented from SAP Gateway 2.0 SP 09 onwards (6.2). Check the documentation of your release.

---

## 10 Destinations and System Alias

Rule 2.7 states the principle. This section adds what the DPC does with the destination; the cookbook file [`../DESTINATION/Destination.abap`](../DESTINATION/Destination.abap) shows the three ways in use.

### 10.1 Get the RFC destination from the framework's system-alias routing

Example 2 of the cookbook asks the framework for the destination of the service's system alias. In the source read for these rules, `/IWBEP/CL_SB_GEN_DPC_RT_UTIL=>GET_RFC_DESTINATION` gets the destination finder from the data provider facade and returns `get_rfc_destination_via_rout( )`. An initial destination or `NONE` means that the backend is the local system, and the function module is called without `DESTINATION`.

The other two examples of the cookbook are anti-patterns:

- Example 1 reads the Gateway configuration tables and names a service in code;
- Example 3 maps `sy-sysid` to a destination name, against [ABAPGuide Rule 8.5](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#85-never-hard-code-credentials-hosts-or-destinations).

> ⚠️ **VERSION-DEPENDENT: destination lookup.** Read in the source of one sandbox release.
>
> 📝 **Not a released API.** Verify availability and stability in your system.

### 10.2 Authorize before a remote call; a trusted destination passes the identity, not the authorization

A trusted RFC destination runs the call as the same user on the target system. The called function module must still check that user's authorization ([ABAPGuide Rule 8.10](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#810-check-business-authorizations-at-every-rfc-entry-point)). A destination with a technical user loses the caller's identity, so every business check happens before the call, in the calling system (7.1).

A remote call that fails with `system_failure` or `communication_failure` is a technical error (5.1). The generated helper `/IWBEP/CL_SB_GEN_DPC_RT_UTIL=>RFC_EXCEPTION_HANDLING` makes the same split in the source read (`WHEN 1001.   " Communication failure`). The RFC error text stays in the log, not in the response (5.5).

> ⚠️ **VERSION-DEPENDENT: generated RFC error handling.** Read in the source of one sandbox release.
>
> 📝 **Not a released API.** Verify availability and stability in your system.

This is a team rule.

---

## 11 Performance

Measure first, according to [ABAPGuide Rule 9.1](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#91-measure-before-you-optimise). SAP's troubleshooting overview names the performance trace `/IWFND/TRACES` for OData requests ([Which Tools Can Be Used for Troubleshooting?](https://help.sap.com/doc/saphelp_nw74/7.4.16/en-US/05/2ffe50645c741ae10000000a423f68/content.htm)).

### 11.1 Push `$filter`, `$orderby`, `$top` and `$skip` into the database read; use `/IWBEP/CL_MGW_DATA_UTIL` only for small, bounded sets

In the source read for these rules, `/IWBEP/CL_MGW_DATA_UTIL` filters, sorts and pages an internal table that is already in memory. `PAGING` loops over the table from `$skip` to `$top` (`LOOP AT ct_data ASSIGNING <fs_rec> FROM lv_from TO lv_to.`). A read that fetches everything and cuts in ABAP transfers every row from the database on every page.

Pass the options to ABAP SQL instead ([ABAPGuide Rule 9.2](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#92-push-set-based-work-to-the-database)):

- ranges from `get_filter_select_options( )` to `WHERE ... IN` (7.3);
- `$orderby` to `ORDER BY` (7.3);
- `get_top( )` and `get_skip( )` to `UP TO n ROWS` and `OFFSET`.

One statement then applies the order of 4.3 by itself. Use the utility class only where the data source cannot do it, such as the result table of a BAPI, and only for a bounded set (11.2).

> ⚠️ **VERSION-DEPENDENT: data utility.** Read in the source of one sandbox release.
>
> 📝 **Not a released API.** Verify availability and stability in your system.

### 11.2 Bound every entity-set read, also when the client sends no `$top`

`get_top( )` returns the `$top` of the request. In the source read it is initial when the client sends none (`rv_top = mr_request->*-paging-top.`), and `PAGING` then returns every line. Set a maximum page size per entity set and apply it when `$top` is missing or larger.

> ⚠️ **VERSION-DEPENDENT: paging values.** Read in the source of `/IWBEP/CL_MGW_REQUEST` on one sandbox release.

A consumer that really needs all rows pages through them; SAP's feature overview lists server-driven paging with `$skiptoken` from SP 04 ([OData in SAP Gateway - Feature Overview](https://help.sap.com/doc/saphelp_nw75/7.5.5/en-US/97/422751c639276ee10000000a445394/content.htm)).

This is a team rule.

### 11.3 Answer `$inlinecount` and `$count` with a count on the database

`io_tech_request_context->has_inlinecount( )` and `has_count( )` tell whether the client asked for a count. Answer with `SELECT COUNT(*)` and the same `WHERE` condition as the page, never by reading all rows and counting them in ABAP. Fill `es_response_context-inlinecount` before paging (4.3).

Count only when asked: a count on a large table costs a second statement.

This is a team rule.

### 11.4 Keep the cost of `$expand` in view: a navigation is read once per parent entity

Unless the DPC resolves an expansion itself (4.6), the framework reads a navigation through its own methods, once for each entity of the parent result. An `$expand` on a page of 100 headers runs 100 item reads. Therefore:

- a navigation read uses the key and an index, never a scan;
- a list that is always expanded gets one set-based read in `GET_EXPANDED_ENTITYSET` (4.6);
- an expansion over several levels is checked in the performance trace before it goes live.

This is a team rule.

---

## 12 Testing

### 12.1 Test the business logic with ABAP Unit in the classes behind the DPC

The logic lives in `zcl_zsm_` classes behind interfaces (4.2), so ABAP Unit tests it without Gateway. The test rules are ABAPGuide section 10, in particular [ABAPGuide Rule 10.1](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#101-write-abap-unit-tests-for-every-new-class), [ABAPGuide Rule 10.6](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#106-replace-dependencies-with-test-doubles-through-interfaces-and-cl_abap_testdouble) and [ABAPGuide Rule 10.8](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#108-isolate-database-access-with-the-abap-sql-and-cds-test-double-frameworks-never-use-real-data): test doubles through interfaces, and no real data. An authorization check behind an interface is replaced by a double ([ABAPGuide Rule 8.17](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#817-put-authorization-checks-behind-an-interface-test-the-business-logic-with-a-double-and-the-check-with-the-abap-unit-authorization-test-environment)).

This is a team rule.

### 12.2 Keep the DPC thin, and test it end to end in the SAP Gateway Client

A DPC method works with framework objects such as `io_tech_request_context` and `mo_context`. This guide does not unit-test it. That is a stated exception to [ABAPGuide Rule 10.1](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#101-write-abap-unit-tests-for-every-new-class) for `zcl_zsm_mpc_ext` and `zcl_zsm_dpc_ext`. It holds only as long as they stay thin; every class they call is unit-tested (12.1). It keeps it thin (4.2) and tests it through the service in the SAP Gateway Client `/IWFND/GW_CLIENT`. SAP's troubleshooting overview names the client for testing a service without a consumer, and the error logs `/IWFND/ERROR_LOG` (hub) and `/IWBEP/ERROR_LOG` (backend) ([Which Tools Can Be Used for Troubleshooting?](https://help.sap.com/doc/saphelp_nw74/7.4.16/en-US/05/2ffe50645c741ae10000000a423f68/content.htm)).

Cover at least what ABAP Unit cannot reach:

| Case | Expected result | Rule |
|---|---|---|
| Entity set with `$filter`, `$orderby`, `$top`, `$skip`, `$inlinecount` | correct page and count | 4.3, 11.1, 11.3 |
| Entity set without `$top` | at most the maximum page size | 11.2 |
| Key that does not exist | HTTP 404 with a message of `zsm_msg` | 4.5, 5.1 |
| Initial key | HTTP 400 with a message of `zsm_msg` | 5.1 |
| User without authorization | error, no data | 7.1 |
| Modifying request without CSRF token | HTTP 403 | 7.4 |
| Changeset with a failing second operation | no change from the first operation | 6.1, 6.2 |
| Unexpected error | safe message, no system exception text in the details | 5.5 |
| Stream with a type outside the allow-list | HTTP 415 | 8.2 |

Run these tests with test data the test brings, never with real business data ([ABAPGuide Rule 10.8](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#108-isolate-database-access-with-the-abap-sql-and-cds-test-double-frameworks-never-use-real-data)). This is a team rule.

---

## 13 Quality Gates and AI Assistance

### 13.1 Release no service code that fails the syntax check, ABAP Unit or ATC

[ABAPGuide Rule 13.1](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#131-release-nothing-that-fails-the-syntax-check-abap-unit-or-atc-with-the-team-check-variant) and [ABAPGuide Rule 13.2](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#132-fix-every-atc-finding-or-exempt-it-with-a-written-reason) apply to `MPC_EXT`, `DPC_EXT` and the classes behind them. In addition, a Gateway change leaves the development system only after:

- the SEGW project generates without errors;
- `$metadata` loads in the SAP Gateway Client after a model change;
- the end-to-end cases of 12.2 that the change touches pass.

This is a team rule.

### 13.2 Claim a test or an activation only after it ran, and record it without system data

"Activated" and "tested" are claims about one run on one system ([ABAPGuide Rule 13.5](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#135-claim-a-check-in-the-guides-only-after-it-ran-and-record-it), [ABAPGuide Rule 15.7](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#157-treat-a-tools-success-message-as-a-claim-read-back-the-result), as in [CDSGuide Rule 14.2](https://github.com/serhatmercan/CDSGuide/blob/master/docs/CDS-Development-Rules.md#142-claim-activation-only-after-it-ran-and-record-it-per-generation-and-system)). Record the result without system IDs, clients, users, hosts or service URLs of real systems. A finding from SAP source in this document names the class and method and says that it was read on one sandbox release (0.1).

This is a team rule.

### 13.3 Let an assistant work only in a sandbox, and review generated Gateway code against this checklist

An assistant connected to a system works under [ABAPGuide Rule 15.6](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#156-connect-an-assistant-only-to-your-own-sandbox-and-restrict-what-it-may-write): only your own development or sandbox systems, local test objects with placeholder names, no transport requests. The assistant deletes its test objects when the task is done and lists them.

Generated Gateway code looks plausible even where it is wrong. Review it for these failures before accepting it:

| Check | Rule |
|---|---|
| No change to the generated base classes | 3.1 |
| No `COMMIT WORK`, `ROLLBACK WORK` or local `BAPI_TRANSACTION_COMMIT` in CRUD methods | 6.1, 6.3 |
| Business authorization marked; no invented authorization object | 7.1, [ABAPGuide Rule 8.2](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#82-in-guide-examples-mark-where-the-check-belongs-never-invent-an-authorization-object) |
| Identity from `sy-uname` only | 7.2 |
| No query option or Slug pasted into SQL text or headers | 7.3, 8.1, 8.3 |
| Changing function imports use `POST` | 3.4, 7.4 |
| Message container filled; business vs technical exception; explicit status | 5.1, 5.2 |
| No system exception as `previous` | 5.5 |
| Paging and filtering on the database; bounded reads | 11.1, 11.2 |
| No OData V4 syntax or RAP terms | 1.3 |
| No invented framework method; source-based facts labelled `VERSION-DEPENDENT` | 1.4 |

These are team rules, the Gateway counterpart of [ABAPGuide Rule 15.2](https://github.com/serhatmercan/ABAPGuide/blob/master/docs/ABAP-Development-Rules.md#152-review-generated-abap-against-this-checklist-before-accepting-it).
